(* The HTTP/1.1 server every stand-in answers from: cohttp's request and
   response codecs, over cohttp-eio's IO, on a socket this module accepts.

   cohttp-eio's own server writes a response's head before its handler may
   decide anything, and keeps the socket from it, so it cannot hold a request
   unanswered while watching for its client to leave, or end a connection
   halfway through a body. Those are what stand-ins are for, so the accept
   loop is the harness's own; everything on the wire is cohttp's. *)

open Wire

type request = {
  meth : string;
  path : string;
  query : (string * string list) list;
  headers : Http.Header.t;
  body : string;
  mutable abandoned : bool;
      (** Whether the client ended the connection before it was answered in
          full. *)
}

type reply = { status : int; headers : (string * string) list; body : string }

type answer =
  | Reply of reply
  | Stream of {
      status : int;
      headers : (string * string) list;
      events : (string -> unit) -> unit;
    }
      (** A chunked body: each string [events] writes reaches the client before
          [events] goes on. *)
  | Held of reply option Eio.Promise.t
      (** Not answered until the promise is resolved: with a reply, or with
          [None], which ends the connection unanswered. *)
  | Dropped  (** The connection is ended with no byte of an answer. *)
  | Partly of reply * int
      (** The head, stating the whole body's length, and that many of its bytes;
          then nothing, until the client ends the connection. *)
  | Slowly of reply * float
      (** As [Reply], but with its body in three parts, each this many seconds
          after the one before. *)

type t = { port : int; origin : string; stop : unit -> unit }

exception Drop

let json_reply status json =
  {
    status;
    headers = [ ("content-type", "application/json") ];
    body = Yojson.Safe.to_string json;
  }

let read_body (request : Http.Request.t) ic =
  match Http.Request.has_body request with
  | `No -> ""
  | `Unknown | `Yes ->
      let reader = Request_io.make_body_reader request ic in
      let buffer = Buffer.create 1024 in
      let rec chunks () =
        match Request_io.read_body_chunk reader with
        | Cohttp.Transfer.Chunk text ->
            Buffer.add_string buffer text;
            chunks ()
        | Final_chunk text -> Buffer.add_string buffer text
        | Done -> ()
      in
      chunks ();
      Buffer.contents buffer

let head status headers =
  Http.Response.make
    ~status:(Http.Status.of_int status)
    ~headers:(Http.Header.of_list headers)
    ()

(* The headers of [reply] and its body's length, which every answer that is
   no stream states. *)
let framed (reply : reply) =
  reply.headers
  @ [ ("content-length", string_of_int (String.length reply.body)) ]

let write_reply oc ~keep_alive reply =
  let headers =
    framed reply
    @ [ ("connection", if keep_alive then "keep-alive" else "close") ]
  in
  Response_io.write ~flush:true
    (fun writer -> Response_io.write_body writer reply.body)
    (head reply.status headers)
    oc

(* Wait until the client ends the connection: it sends nothing more while it
   waits for an answer. *)
let until_gone ic =
  match Eio.Buf_read.ensure ic 1 with
  | () -> `Spoke
  | exception End_of_file -> `Gone
  | exception Eio.Io _ -> `Gone

let connection handler flow _peer =
  let ic = Eio.Buf_read.of_flow ~max_size:max_int flow in
  Eio.Buf_write.with_flow flow @@ fun oc ->
  let rec next () =
    match Request_io.read ic with
    | `Eof | `Invalid _ -> ()
    | `Ok request -> (
        let body = read_body request ic in
        let uri = Uri.of_string (Http.Request.resource request) in
        let asked =
          {
            meth = Http.Method.to_string request.meth;
            path = Uri.path uri;
            query = Uri.query uri;
            headers = request.headers;
            body;
            abandoned = false;
          }
        in
        let keep_alive = Http.Request.is_keep_alive request in
        let again () = if keep_alive then next () in
        match handler asked with
        | Reply reply ->
            write_reply oc ~keep_alive reply;
            again ()
        | Stream { status; headers; events } ->
            let headers =
              headers
              @ [ ("transfer-encoding", "chunked"); ("connection", "close") ]
            in
            (* A client on a stream sends nothing more: one that ends the
               connection has left, and [events] is cancelled then. *)
            Eio.Fiber.first
              (fun () ->
                Response_io.write ~flush:true
                  (fun writer ->
                    events (fun text ->
                        Response_io.write_body writer text;
                        Eio.Buf_write.flush oc))
                  (head status headers) oc)
              (fun () ->
                match until_gone ic with
                | `Gone ->
                    asked.abandoned <- true;
                    raise Drop
                | `Spoke -> Eio.Fiber.await_cancel ())
        | Held answered -> (
            match
              Eio.Fiber.first
                (fun () -> `Answered (Eio.Promise.await answered))
                (fun () -> until_gone ic)
            with
            | `Answered (Some reply) ->
                write_reply oc ~keep_alive reply;
                again ()
            | `Answered None -> raise Drop
            | `Gone | `Spoke ->
                asked.abandoned <- true;
                raise Drop)
        | Dropped -> raise Drop
        | Partly (reply, sent) ->
            Response_io.write_header (head reply.status (framed reply)) oc;
            Eio.Buf_write.string oc (String.sub reply.body 0 sent);
            Eio.Buf_write.flush oc;
            ignore (until_gone ic : [ `Gone | `Spoke ]);
            asked.abandoned <- true;
            raise Drop
        | Slowly (reply, pause) ->
            Response_io.write_header (head reply.status (framed reply)) oc;
            let cut part = String.length reply.body * part / 3 in
            List.iter
              (fun part ->
                if part > 0 then Run.sleep pause;
                Eio.Buf_write.string oc
                  (String.sub reply.body (cut part) (cut (part + 1) - cut part));
                Eio.Buf_write.flush oc)
              [ 0; 1; 2 ];
            again ())
  in
  next ()

let listen sw address =
  Eio.Net.listen ~sw ~backlog:128 ~reuse_addr:true (Run.net ()) address

(* Serve [handler] on each of [sockets], until [stop], which ends every
   connection, kept-alive ones too. *)
let serving sw sockets handler ~port ~origin =
  let stopping, stop = Eio.Promise.create () in
  let stopped, closed = Eio.Promise.create () in
  Eio.Fiber.fork ~sw (fun () ->
      Eio.Fiber.first
        (fun () -> Eio.Promise.await stopping)
        (fun () ->
          Eio.Fiber.List.iter
            (fun socket ->
              Eio.Net.run_server socket
                ~on_error:(function Drop -> () | _ -> ())
                (connection handler))
            sockets);
      List.iter Eio.Resource.close sockets;
      Eio.Promise.resolve closed ());
  {
    port;
    origin;
    stop =
      (fun () ->
        if not (Eio.Promise.is_resolved stopping) then
          Eio.Promise.resolve stop ();
        Eio.Promise.await stopped);
  }

(* Serve [handler] on a port of 127.0.0.1 the system picks. *)
let start handler =
  let sw = Run.sw () in
  let socket = listen sw (`Tcp (Eio.Net.Ipaddr.V4.loopback, 0)) in
  let port =
    match Eio.Net.listening_addr socket with
    | `Tcp (_, port) -> port
    | `Unix _ -> failwith "a stand-in listens on TCP"
  in
  serving sw [ socket ] handler ~port
    ~origin:(Printf.sprintf "http://127.0.0.1:%d" port)

(* Whether [failure] says this machine has no such address to listen on:
   ::1, where IPv6 is off or not built in. eio_posix raises a socket's errors
   as Unix's own exception, eio_linux as Eio's. *)
let unavailable = function
  | Unix.Unix_error ((EADDRNOTAVAIL | EAFNOSUPPORT), _, _)
  | Eio.Io
      (Eio.Exn.X (Eio_unix.Unix_error ((EADDRNOTAVAIL | EAFNOSUPPORT), _, _)), _)
    ->
      true
  | _ -> false

(* Serve [handler] at [port] on every address [host] names here, so a client
   told only [host] reaches it whichever of them it tries. An address this
   machine has none of is passed over; any other that cannot be listened on
   fails, the port in use among them. *)
let start_at ~host ~port handler =
  let sw = Run.sw () in
  let sockets =
    List.fold_left
      (fun sockets address ->
        match listen sw address with
        | socket -> socket :: sockets
        | exception failure when unavailable failure -> sockets
        | exception failure ->
            List.iter Eio.Resource.close sockets;
            failwith
              (Printf.sprintf "%s:%d cannot be listened on: %s" host port
                 (Printexc.to_string failure)))
      []
      (List.sort_uniq compare
         (Eio.Net.getaddrinfo_stream ~service:(string_of_int port) (Run.net ())
            host))
  in
  if sockets = [] then
    failwith (Printf.sprintf "%s names no address here to listen on" host);
  serving sw sockets handler ~port
    ~origin:(Printf.sprintf "http://%s:%d" host port)
