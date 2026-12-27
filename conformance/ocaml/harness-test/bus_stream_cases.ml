(* A stream's listener is attached once the stream is open, and by then the
   gateway may have sent it more: a request that came first is one the suite's
   responder must answer all the same. *)

open Xynolog_conformance
open Expect

let hears_what_came_before () =
  let attached, attach = Eio.Promise.create () in
  let server =
    Serve.start (fun _ ->
        Serve.Stream
          {
            status = 200;
            headers = [ ("content-type", "text/event-stream") ];
            events =
              (fun write ->
                write "event: one\ndata: 1\n\nevent: two\ndata: 2\n\n";
                Eio.Promise.await attached;
                write "event: three\ndata: 3\n\n");
          })
  in
  Fun.protect ~finally:server.stop @@ fun () ->
  match Bus_stream.subscribe server.origin None (`Assoc []) with
  | Refused reply ->
      failwith (Printf.sprintf "the stream answered %d" reply.status)
  | Stream stream ->
      let message named (m : Bus_stream.message) = m.event = named in
      let comes named =
        ignore
          (Bus_stream.next stream named (message named) : Bus_stream.message)
      in
      comes "two";
      let heard = ref [] in
      Bus_stream.on stream (fun m -> heard := m.event :: !heard);
      Eio.Promise.resolve attach ();
      comes "three";
      Bus_stream.close stream;
      let heard = List.rev !heard in
      check
        ("it heard " ^ String.concat ", " heard)
        (heard = [ "one"; "two"; "three" ])

let tests =
  [
    Testo.create ~category:[ "a stream's listener" ]
      "hears what came before it, and what comes after, each once and in order"
      hears_what_came_before;
  ]
