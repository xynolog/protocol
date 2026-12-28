(* A stand-in Archivist: the knowledge base's record and bytes, over the
   HTTP surface the Archivist serves (definitions/archivist/openapi.ml) —
   the recording upload, which answers a repeat by its Idempotency-Key, the
   addition of a representation to a resource, byte reads by resource, by
   checksum, by media type and by range, its linked-data description among
   them, a resource's annotations, a conversation's messages, texts, turns and
   runs, and the sequence-ranged event read that backs replay.
   It checks the caller's token as the real one does (an issuer token
   carrying the service role) and records every call, so a case can see what
   the gateway sent it.

   It is held to the Archivist's spec, as the real Archivist's own tests
   are: every request the gateway sends must be a declared operation
   carrying what the operation requires, and every reply the stand-in gives
   must match its declaration. Anything else lands in [violations], which
   fail the case. *)

type call = {
  meth : string;
  path : string;  (** With its query. *)
  claims : Jose.Jwt.t option;
  headers : Http.Header.t;
  abandoned : unit -> bool;
      (** Whether the gateway has left it before it was answered in full. *)
}

(* An upload the stand-in stored and recorded: the multipart fields, the
   file, the resource's further files in order, what its form said that the
   route does not take, who the gateway named, and the key it forwarded. *)
type upload = {
  fields : (string * string) list;
  file : string;
  further : string list;
  strays : string list;
  principal : string;
  key : string;
  resource_id : string;
}

(* A representation the stand-in was asked to add to a resource. *)
type addition = {
  added_to : string;
  added_fields : (string * string) list;
  added_file : string;
  added_strays : string list;
      (** What its form said that the route does not take. *)
  added_by : string;
  added_under : string;  (** The key the gateway forwarded. *)
  added_anew : bool;  (** Whether the resource did not have it already. *)
}

(* A message, or a text given to a model, as the gateway sent it on. *)
type said = {
  said_at : string;  (** The path it was sent to. *)
  said_fields : (string * string) list;
  said_file : string;
  said_strays : string list;
      (** What its form said that the route does not take. *)
  said_by : string;
  said_id : string;  (** The resource it was answered with. *)
}

let sha256 bytes = Digestif.SHA256.(to_hex (digest_string bytes))

type stored = {
  storage_uri : string;
  media_type : string;
  rel : string;
  language : string option;
  instrument : Yojson.Safe.t option;
  read_from : string option;
      (** The checksum of the content an anchored text was read from. *)
  by : string option;  (** Who added it, where an upload did. *)
  recorded_as : string option;
      (** The checksum its record has, where that is not to be its bytes' own:
          those of a file written over since. *)
}

(* A file a case gives a resource, as [rel]. *)
let file_as ?recorded_as ~rel storage_uri media_type =
  {
    storage_uri;
    media_type;
    rel;
    language = None;
    instrument = None;
    read_from = None;
    by = None;
    recorded_as;
  }

(* The display of a resource, of which the stand-in keeps no more than this. *)
let display storage_uri media_type =
  file_as ~rel:"display" storage_uri media_type

(* An anchored text of the resource [id], read from content of [read_from]. It
   is at a place of the stand-in's own, one for each content: where one goes is
   the Archivist's to choose, and nobody's to count on. *)
let anchored_text ?language ?instrument ?by id read_from =
  {
    storage_uri = Printf.sprintf "file://anchored-text/%s/%s" id read_from;
    media_type = Page_anchored_text.media_type;
    rel = Page_anchored_text.rel;
    language;
    instrument;
    read_from = Some read_from;
    by;
    recorded_as = None;
  }

(* A file of a resource, as its record has it. *)
let representation stored bytes =
  `Assoc
    ([
       ("mediaType", `String stored.media_type);
       ("checksum", `String (sha256 bytes));
       ("byteSize", `Int (String.length bytes));
       ("rel", `String stored.rel);
       ("storageUri", `String stored.storage_uri);
     ]
    @ List.filter_map
        (fun (name, value) -> Option.map (fun value -> (name, value)) value)
        [
          ("language", Option.map (fun said -> `String said) stored.language);
          ("instrument", stored.instrument);
          ( "contentChecksum",
            Option.map (fun checksum -> `String checksum) stored.read_from );
          ( "conformsTo",
            Option.map (fun _ -> Page_anchored_text.shape ()) stored.read_from
          );
        ])

(* Whether a resource whose display has the checksum [display] shows this file
   of its: any but an anchored text that says it was read from another content. A
   case may give one that does not say. *)
let shows ~display stored =
  match stored.read_from with
  | None -> true
  | Some read_from -> display = Some read_from

(* The checksums of the contents the display of the resource [id] was given: by
   an upload of these that made it, and by these events of its log. *)
let contents_given ~uploads ~events id =
  List.filter_map
    (fun (upload : upload) ->
      if upload.resource_id = id then Some (sha256 upload.file) else None)
    uploads
  @ List.filter_map
      (fun event ->
        match Protocol.at event [ "type" ] with
        | Some (`String ("yield:created" | "yield:cloned" | "yield:updated")) ->
            Option.map Yojson.Safe.Util.to_string
              (Protocol.at event [ "payload"; "contentChecksum" ])
        | Some (`String "yield:representation-added")
          when Protocol.at event [ "payload"; "representation"; "rel" ]
               = Some (`String "display") ->
            Option.map Yojson.Safe.Util.to_string
              (Protocol.at event [ "payload"; "representation"; "checksum" ])
        | _ -> None)
      events

(* What adding [file] as an anchored text of the resource [id] comes to, as
   ARCHIVIST.md § The HTTP surface says: the one its content has from then on,
   and whether this upload put it there; or the refusal, by its name in
   definitions/tables/archivist/messages.ml, with what fills it. [display] is
   the resource's own, with its bytes, [had] the checksums of the contents it
   was given, and [texts] the anchored texts it was given, each with
   its bytes, one at most of a content. *)
let text_added ~display ~had ~texts ~by id fields file =
  let field name = List.assoc_opt name fields in
  let read_from = List.assoc "contentChecksum" fields in
  let held =
    List.find_opt (fun (text, _) -> text.read_from = Some read_from) texts
  in
  let of_held = Option.map (fun (_, bytes) -> sha256 bytes) held in
  let added =
    anchored_text ?language:(field "language")
      ?instrument:(Option.map Yojson.Safe.from_string (field "instrument"))
      ~by id read_from
  in
  match (Page_anchored_text.unpacked file, display) with
  | exception Failure why ->
      Error ("representation-not-an-anchored-text", [ ("why", why) ])
  | _, None -> Error ("representation-no-resource", [])
  | _, Some ({ media_type; _ }, _)
    when not (Page_anchored_text.is_derived media_type) ->
      Error ("representation-text-not-derived", [ ("type", media_type) ])
  | _, Some (_, content) when not (List.mem read_from (sha256 content :: had))
    ->
      Error ("representation-text-of-other-content", [])
  | _ when held = Some (added, file) -> Ok (added, false)
  | _ when field "replaces" <> of_held ->
      Error
        ( "representation-text-replaced",
          [ ("checksum", Option.value ~default:"none" of_held) ] )
  | _ -> Ok (added, true)

(* Behaviour switches a case flips. *)
type mode = {
  mutable passes_on : (Serve.request -> Serve.reply option) option;
      (** Where a world has a real Archivist: what that one answers a request of
          the gateway's, or None while it is down. The stand-in then answers
          nothing itself, and holds both to the spec. *)
  mutable refuses_gateway : bool;
      (** Every token is refused: the gateway's service account has lost the
          Archivist. *)
  mutable replay_delay : float;  (** The event read waits this long, s. *)
  mutable replay_fails : string option;
      (** The resource whose event read answers 500. *)
  mutable replay_answer : Yojson.Safe.t option;
      (** The event read answers this body instead, whatever it is — for a case
          that needs the Archivist to answer outside its spec. It lands in
          [violations] like any off-spec reply; the case expects that, and
          clears it. *)
  mutable refuse_uploads : (int * string) option;
      (** An upload is refused: answered this status, with this reason. *)
  mutable refuse_additions : (int * string) option;
      (** The addition of a representation is refused: answered this status,
          with this reason. *)
  mutable hangs_up : int;
      (** This many requests, from the next, are recorded and read whole, and
          then their connection is closed with no answer. *)
  records_unanswered : (string, unit) Hashtbl.t;
      (** An upload of a storageUri here is stored and recorded, once, and then
          never answered: a resource made whose id the gateway was never told.
          Its repeat is answered. *)
  unanswered : (string, unit) Hashtbl.t;
      (** A read of a resource id, or an upload of a storageUri, here is read
          whole and never answered. *)
  answered_in_part : (string, unit) Hashtbl.t;
      (** A read of the bytes of a resource id here is answered its head and the
          first half of its bytes, and then nothing. *)
  answered_slowly : (string, float) Hashtbl.t;
      (** A read of the bytes of a resource id here is answered in three parts,
          each this many seconds after the one before. *)
  mutable once_read : (string -> unit) option;
      (** Told of each read of a resource's bytes, once the answer's are in
          hand: what happens to the resource while they are on their way. *)
  mutable once_uploaded : (string -> unit) option;
      (** Told of each resource an upload made, before the upload is answered:
          what happens while whoever sent it waits. *)
}

type t = {
  server : Serve.t;
  host : string;
  port : int;
  calls : call Dynarray.t;
  violations : string Dynarray.t;
      (** Everything the gateway or the stand-in did outside the Archivist's
          spec. *)
  content : (string, string) Hashtbl.t;  (** Bytes by storageUri. *)
  resources : (string, stored) Hashtbl.t;  (** Each resource's display. *)
  beside : (string, stored list) Hashtbl.t;
      (** Each resource's representations added since it was made. *)
  events : (string, Yojson.Safe.t list) Hashtbl.t;
      (** The record's events, per resource, as StoredEventResponse. *)
  descriptions : (string, Yojson.Safe.t) Hashtbl.t;
  annotations : (string, unit -> Yojson.Safe.t option) Hashtbl.t;
      (** What a read of a resource's annotations is answered, asked afresh at
          each read. None, or no entry, is answered 404. *)
  uploads : upload Dynarray.t;
  additions : addition Dynarray.t;
  said : said Dynarray.t;
  conversations : (string, Yojson.Safe.t) Hashtbl.t;
      (** What a read of a conversation is answered, by its id. None is answered
          404. *)
  runs : (string * string, Yojson.Safe.t) Hashtbl.t;
      (** What a read of a run is answered, by its conversation's id and its
          own. *)
  mode : mode;
}

(* The resource [id] has [stored] from now on, beside its display, in place of
   any file that was where it is. *)
let put_beside ~content ~beside id stored bytes =
  Hashtbl.replace content stored.storage_uri bytes;
  Hashtbl.replace beside id
    (List.filter
       (fun held -> held.storage_uri <> stored.storage_uri)
       (Option.value ~default:[] (Hashtbl.find_opt beside id))
    @ [ stored ])

let hold_beside t = put_beside ~content:t.content ~beside:t.beside

(* The description a read of the resource [id] is given, called [name], with
   [representations]. *)
let description ?(representations = []) id name =
  `Assoc
    [
      ( "resource",
        `Assoc
          [
            ("@context", `String "https://schema.org/");
            ("@id", `String id);
            ("name", `String name);
            ("representations", `List representations);
          ] );
      ("annotations", `List []);
    ]

(* A resource of [t]'s that has what a case of
   definitions/tables/archivist/accept_cases.ml holds: its id. *)
let holding t held =
  let id = "res-" ^ Fresh.uuid () in
  let place (one : Accept.Cases.representations_item) =
    Printf.sprintf "file://%s/%s" id one.name
  in
  let displays, others =
    List.partition (fun one -> Accept.rel one = "display") held
  in
  let shown = List.hd displays in
  let content = Accept.bytes_of shown in
  Hashtbl.replace t.resources id (display (place shown) shown.media_type);
  Hashtbl.replace t.content (place shown) content;
  List.iter
    (fun (one : Accept.Cases.representations_item) ->
      let rel = Accept.rel one in
      hold_beside t id
        (if rel = Page_anchored_text.rel then anchored_text id (sha256 content)
         else file_as ~rel (place one) one.media_type)
        (Accept.bytes_of one))
    others;
  Hashtbl.replace t.descriptions id (description id "Held");
  id

let request_problems (operation : Openapi.operation) (request : Serve.request) =
  let where = Printf.sprintf "the gateway's %s %s" request.meth request.path in
  List.filter_map
    (fun (p : Openapi.parameter) ->
      let value =
        match p.in_ with
        | Header -> Http.Header.get request.headers p.name
        | Query ->
            Option.bind (List.assoc_opt p.name request.query) (function
              | v :: _ -> Some v
              | [] -> None)
        | Path -> Some "path"
      in
      match (value, p.in_) with
      | None, _ when p.required ->
          Some (Printf.sprintf "%s carries no parameter %s" where p.name)
      | Some value, (Header | Query) -> (
          let typed =
            match int_of_string_opt value with
            | Some n when Protocol.refusals p.schema (`Int n) = [] -> `Int n
            | _ -> `String value
          in
          match Protocol.refusals p.schema typed with
          | [] -> None
          | refusals ->
              Some
                (Printf.sprintf "%s: %s=%s (%s)" where p.name value
                   (String.concat "; " refusals)))
      | _ -> None)
    (Protocol.parameters operation)
  @
  if
    operation.security <> []
    && not
         (match Http.Header.get request.headers "authorization" with
         | Some h -> String.starts_with ~prefix:"Bearer " h
         | None -> false)
  then [ where ^ " carries no bearer token" ]
  else []

let upload_required () =
  match Protocol.component Archivist "ResourceUpload" with
  | Schema { required = Some required; _ } -> required
  | _ -> failwith "the Archivist's ResourceUpload requires nothing"

(* A multipart form's fields, its [file], its [representation] files in order,
   and the names of what its route does not take: a field or a [file] said
   again, and a file of any other name, which [representation] is too unless
   the route takes [further] files. *)
let form_of ~further parts =
  let files =
    List.filter_map
      (function name, Some _, bytes -> Some (name, bytes) | _ -> None)
      parts
  in
  let fields =
    List.filter_map
      (function name, None, value -> Some (name, value) | _ -> None)
      parts
  in
  let repeatable (name, _) = further && name = "representation" in
  let representations, others = List.partition repeatable files in
  let rec strays seen = function
    | [] -> []
    | name :: rest when List.mem name seen -> name :: strays seen rest
    | name :: rest -> strays (name :: seen) rest
  in
  ( fields,
    List.assoc_opt "file" others,
    List.map snd representations,
    strays [] (List.map fst fields)
    @ strays [] (List.filter (String.equal "file") (List.map fst others))
    @ List.filter (( <> ) "file") (List.map fst others) )

(* How an upload's form states no instrument in its field for one: each
   refusal, and empty when it does or has no such field. *)
let instrument_refusals fields =
  match List.assoc_opt "instrument" fields with
  | None -> []
  | Some text -> (
      match Yojson.Safe.from_string text with
      | exception Yojson.Json_error _ -> [ "instrument is not JSON" ]
      | value ->
          List.map
            (fun refusal -> "instrument" ^ refusal)
            (Instruments.refusals value))

(* How the form of an added file is not what the schema its [rel] picks says. *)
let addition_refusals fields file =
  let schema =
    if List.assoc_opt "rel" fields = Some Page_anchored_text.rel then
      "AnchoredTextUpload"
    else "RepresentationUpload"
  in
  Protocol.refusals
    (Protocol.component Archivist schema)
    (`Assoc
       (List.map
          (fun (name, value) -> (name, `String value))
          (fields @ Option.to_list (Option.map (fun b -> ("file", b)) file))))

let start (issuer : Issuer.t) =
  let calls = Dynarray.create () in
  let violations = Dynarray.create () in
  let content = Hashtbl.create 16 in
  let resources = Hashtbl.create 16 in
  let beside = Hashtbl.create 16 in
  let events = Hashtbl.create 16 in
  let uploads = Dynarray.create () in
  let files_beside id = Option.value ~default:[] (Hashtbl.find_opt beside id) in
  let bytes_of stored =
    Option.map
      (fun bytes -> (stored, bytes))
      (Hashtbl.find_opt content stored.storage_uri)
  in
  let recorded_checksum (stored, bytes) =
    Option.value stored.recorded_as ~default:(sha256 bytes)
  in
  (* The files of the resource [id], each with its bytes: its display, and those
     added since it was made that it shows. Those its own upload brought beside
     the display are in that upload alone. *)
  let shown id =
    let display = Option.bind (Hashtbl.find_opt resources id) bytes_of in
    let is_shown (stored, _) =
      shows ~display:(Option.map recorded_checksum display) stored
    in
    Option.to_list display
    @ List.filter is_shown (List.filter_map bytes_of (files_beside id))
  in
  (* The one of them that has this checksum. *)
  let held id checksum =
    List.find_opt (fun file -> recorded_checksum file = checksum) (shown id)
  in
  (* The file of the resource [id] that is [file] once [by] has added it with
     [fields], and whether this puts it there. *)
  let added id by fields file =
    let field name = List.assoc_opt name fields in
    if field "rel" = Some Page_anchored_text.rel then
      text_added ~by id fields file
        ~display:(Option.bind (Hashtbl.find_opt resources id) bytes_of)
        ~had:
          (contents_given id ~uploads:(Dynarray.to_list uploads)
             ~events:(Option.value ~default:[] (Hashtbl.find_opt events id)))
        ~texts:
          (List.filter_map bytes_of
             (List.filter
                (fun stored -> stored.rel = Page_anchored_text.rel)
                (files_beside id)))
    else
      match held id (sha256 file) with
      | Some (stored, _) -> Ok (stored, false)
      | None ->
          Ok
            ( {
                storage_uri = List.assoc "storageUri" fields;
                media_type = List.assoc "format" fields;
                rel = List.assoc "rel" fields;
                language = field "language";
                instrument =
                  Option.map Yojson.Safe.from_string (field "instrument");
                read_from = None;
                by = Some by;
                recorded_as = None;
              },
              true )
  in
  let descriptions = Hashtbl.create 16 in
  let annotations = Hashtbl.create 16 in
  let additions = Dynarray.create () in
  let said = Dynarray.create () in
  let conversations = Hashtbl.create 16 in
  let runs = Hashtbl.create 16 in
  (* Each upload recorded, by its principal and its key: what a repeat is
     answered from. *)
  let keyed = Hashtbl.create 16 in
  let mode =
    {
      passes_on = None;
      refuses_gateway = false;
      replay_delay = 0.;
      replay_fails = None;
      replay_answer = None;
      refuse_uploads = None;
      refuse_additions = None;
      hangs_up = 0;
      records_unanswered = Hashtbl.create 4;
      unanswered = Hashtbl.create 4;
      answered_in_part = Hashtbl.create 4;
      answered_slowly = Hashtbl.create 4;
      once_read = None;
      once_uploaded = None;
    }
  in
  let events_per_answer =
    Protocol.limit Archivist "GET" "/events/resources/{resourceId}" "maxEvents"
  in
  let authorized (request : Serve.request) =
    match Http.Header.get request.headers "authorization" with
    | Some header
      when String.starts_with ~prefix:"Bearer " header
           && not mode.refuses_gateway ->
        Option.bind
          (Issuer.verified issuer
             (String.sub header 7 (String.length header - 7)))
          (fun jwt ->
            match Jose.Jwt.get_yojson_claim jwt "roles" with
            | Some (`List roles)
              when List.mem (`String (Protocol.service_role ())) roles ->
                Some jwt
            | _ -> None)
    | _ -> None
  in
  let handler (request : Serve.request) =
    let claims = authorized request in
    let query =
      match request.query with
      | [] -> ""
      | query -> "?" ^ Uri.encoded_of_query query
    in
    Dynarray.add_last calls
      {
        meth = request.meth;
        path = request.path ^ query;
        claims;
        headers = request.headers;
        abandoned = (fun () -> request.abandoned);
      };
    match Protocol.route Archivist request.meth request.path with
    | None ->
        Dynarray.add_last violations
          (Printf.sprintf
             "the gateway called %s %s, which the Archivist's spec does not \
              declare"
             request.meth request.path);
        Serve.Reply
          (Serve.json_reply 404 (`Assoc [ ("error", `String "not found") ]))
    | Some (template, values) -> (
        let operation = Protocol.operation Archivist request.meth template in
        List.iter
          (Dynarray.add_last violations)
          (request_problems operation request);
        let answer (reply : Serve.reply) =
          List.iter
            (fun problem ->
              Dynarray.add_last violations
                (Printf.sprintf "the stand-in Archivist, %s %s: %s" request.meth
                   request.path problem))
            (Call.non_conformance Archivist request.meth template
               {
                 status = reply.status;
                 headers = Http.Header.of_list (Serve.framed reply);
                 text = reply.body;
                 json = Call.parsed reply.body;
               });
          Serve.Reply reply
        in
        let json ?(headers = []) status body =
          let reply = Serve.json_reply status body in
          answer { reply with headers = reply.headers @ headers }
        in
        let error ?code status text =
          json status
            (`Assoc
               ([ ("error", `String text) ]
               @
               match code with
               | Some c -> [ ("code", `String c) ]
               | None -> []))
        in
        let never () = Serve.Held (fst (Eio.Promise.create ())) in
        match mode.passes_on with
        | Some pass_on -> (
            match pass_on request with
            | Some reply -> answer reply
            | None -> Serve.Dropped)
        | None -> (
            if mode.hangs_up > 0 then (
              mode.hangs_up <- mode.hangs_up - 1;
              Serve.Dropped)
            else if operation.security <> [] && claims = None then
              let presented =
                match Http.Header.get request.headers "authorization" with
                | Some h -> String.starts_with ~prefix:"Bearer " h
                | None -> false
              in
              json 401
                ~headers:
                  [
                    ( "www-authenticate",
                      if presented then "Bearer error=\"invalid_token\""
                      else "Bearer" );
                  ]
                (`Assoc [ ("error", `String "unauthorized") ])
            else
              let id () = snd (List.hd values) in
              let header name = Http.Header.get request.headers name in
              let said_as component =
                match
                  ( Option.bind (header "content-type") (fun kind ->
                        Call.parts kind request.body),
                    header "xynolog-principal" )
                with
                | None, _ ->
                    Dynarray.add_last violations
                      (Printf.sprintf
                         "the gateway's %s %s is not multipart/form-data"
                         request.meth request.path);
                    error 400 "Not multipart/form-data"
                | _, None -> error 400 "Missing Xynolog-Principal"
                | Some parts, Some principal -> (
                    let fields, file, _, strays =
                      form_of ~further:false parts
                    in
                    let text (name, value) = (name, `String value) in
                    match
                      ( Protocol.refusals
                          (Protocol.component Archivist component)
                          (`Assoc
                             (List.map text fields
                             @
                             match file with
                             | Some bytes -> [ ("file", `String bytes) ]
                             | None -> []))
                        @ instrument_refusals fields,
                        mode.refuse_uploads,
                        file )
                    with
                    | (_ :: _ as refusals), _, _ ->
                        error 400 (String.concat "; " refusals)
                    | [], Some (status, reason), _ -> error status reason
                    | [], None, None -> failwith "an upload with no file passed"
                    | [], None, Some file ->
                        (* One sent again is the resource it first made. *)
                        let recorded =
                          match
                            Dynarray.find_opt
                              (fun s ->
                                s.said_at = request.path
                                && s.said_fields = fields && s.said_file = file
                                && s.said_by = principal)
                              said
                          with
                          | Some recorded -> recorded
                          | None ->
                              let recorded =
                                {
                                  said_at = request.path;
                                  said_fields = fields;
                                  said_file = file;
                                  said_strays = strays;
                                  said_by = principal;
                                  said_id = "res-" ^ Fresh.uuid ();
                                }
                              in
                              Dynarray.add_last said recorded;
                              recorded
                        in
                        json 200
                          (`Assoc [ ("resourceId", `String recorded.said_id) ]))
              in
              match template with
              | "/conversations/{conversationId}/turns/{turnId}" ->
                  said_as "MessageUpload"
              | "/given-texts" -> said_as "GivenTextUpload"
              | "/conversations/{conversationId}" -> (
                  match Hashtbl.find_opt conversations (id ()) with
                  | Some held -> json 200 held
                  | None -> error 404 "Conversation not found")
              | "/conversations/{conversationId}/runs/{runId}" -> (
                  let run = List.assoc "runId" values in
                  match Hashtbl.find_opt runs (id (), run) with
                  | Some held -> json 200 held
                  | None ->
                      error 404
                        (if Hashtbl.mem conversations (id ()) then
                           "Run not found"
                         else "Conversation not found"))
              | "/resources" -> (
                  match
                    Option.bind (header "content-type") (fun kind ->
                        Call.parts kind request.body)
                  with
                  | None ->
                      Dynarray.add_last violations
                        "the gateway's POST /resources is not \
                         multipart/form-data";
                      error 400 "Not multipart/form-data"
                  | Some parts -> (
                      let fields, file, further, strays =
                        form_of ~further:true parts
                      in
                      let field name = List.assoc_opt name fields in
                      match field "storageUri" with
                      | Some uri when Hashtbl.mem mode.unanswered uri ->
                          never ()
                      | storage_uri -> (
                          match
                            ( header "xynolog-principal",
                              header "idempotency-key" )
                          with
                          | None, _ -> error 400 "Missing Xynolog-Principal"
                          | _, None -> error 400 "Missing Idempotency-Key"
                          | Some principal, Some key -> (
                              let missing =
                                List.filter
                                  (fun name ->
                                    if name = "file" then file = None
                                    else
                                      match field name with
                                      | None | Some "" -> true
                                      | Some _ -> false)
                                  (upload_required ())
                              in
                              if missing <> [] then
                                error 400
                                  ("Missing required fields: "
                                 ^ String.concat ", " missing)
                              else
                                let storage_uri = Option.get storage_uri
                                and format = Option.get (field "format")
                                and file = Option.get file in
                                let base =
                                  String.lowercase_ascii
                                    (String.trim
                                       (List.hd
                                          (String.split_on_char ';' format)))
                                in
                                if
                                  Protocol.against "SupportedMediaType"
                                    (`String base)
                                  <> []
                                then
                                  error 400 ("Unsupported media type: " ^ base)
                                else
                                  match
                                    Hashtbl.find_opt keyed (principal, key)
                                  with
                                  | Some first ->
                                      (* The key is held to the display: its
                                     fields and its bytes. *)
                                      let of_display fields =
                                        List.sort compare
                                          (List.remove_assoc
                                             "representationFields" fields)
                                      in
                                      if
                                        of_display first.fields
                                        = of_display fields
                                        && first.file = file
                                      then
                                        json 200
                                          (`Assoc
                                             [
                                               ( "resourceId",
                                                 `String first.resource_id );
                                             ])
                                      else
                                        error ~code:"unprocessable" 422
                                          "This Idempotency-Key names a \
                                           resource recorded from other fields \
                                           or other bytes"
                                  | None -> (
                                      match mode.refuse_uploads with
                                      | Some (status, reason) ->
                                          error status reason
                                      | None ->
                                          let resource_id =
                                            "res-" ^ Fresh.uuid ()
                                          in
                                          Hashtbl.replace content storage_uri
                                            file;
                                          Hashtbl.replace resources resource_id
                                            (display storage_uri format);
                                          let recorded =
                                            {
                                              fields;
                                              file;
                                              further;
                                              strays;
                                              principal;
                                              key;
                                              resource_id;
                                            }
                                          in
                                          Dynarray.add_last uploads recorded;
                                          Hashtbl.replace keyed (principal, key)
                                            recorded;
                                          Option.iter
                                            (fun told -> told resource_id)
                                            mode.once_uploaded;
                                          if
                                            Hashtbl.mem mode.records_unanswered
                                              storage_uri
                                          then (
                                            Hashtbl.remove
                                              mode.records_unanswered
                                              storage_uri;
                                            never ())
                                          else
                                            json 200
                                              (`Assoc
                                                 [
                                                   ( "resourceId",
                                                     `String resource_id );
                                                 ]))))))
              | _ when Hashtbl.mem mode.unanswered (id ()) -> never ()
              | "/resources/{id}/representations" -> (
                  match
                    ( Option.bind (header "content-type") (fun kind ->
                          Call.parts kind request.body),
                      header "xynolog-principal",
                      header "idempotency-key" )
                  with
                  | None, _, _ ->
                      Dynarray.add_last violations
                        "the gateway's addition of a representation is not \
                         multipart/form-data";
                      error 400 "Not multipart/form-data"
                  | _, None, _ -> error 400 "Missing Xynolog-Principal"
                  | _, _, None -> error 400 "Missing Idempotency-Key"
                  | Some parts, Some principal, Some key -> (
                      let fields, file, _, strays =
                        form_of ~further:false parts
                      in
                      match
                        ( addition_refusals fields file
                          @ instrument_refusals fields,
                          mode.refuse_additions,
                          file )
                      with
                      | (_ :: _ as refusals), _, _ ->
                          error 400 (String.concat "; " refusals)
                      | [], Some (status, reason), _ -> error status reason
                      | [], None, None ->
                          failwith "an upload with no file passed"
                      | [], None, Some file -> (
                          match added (id ()) principal fields file with
                          | Error (name, fill) ->
                              json (Protocol.archivist_error name).status
                                (Protocol.archivist_error_body name fill)
                          | Ok (stored, anew) ->
                              Dynarray.add_last additions
                                {
                                  added_to = id ();
                                  added_fields = fields;
                                  added_file = file;
                                  added_strays = strays;
                                  added_by = principal;
                                  added_under = key;
                                  added_anew = anew;
                                };
                              if anew then
                                put_beside ~content ~beside (id ()) stored file;
                              json 200
                                (`Assoc
                                   [
                                     ( "representation",
                                       representation stored file );
                                   ]))))
              | "/resources/{id}/annotations" -> (
                  match
                    Option.bind
                      (Hashtbl.find_opt annotations (id ()))
                      (fun held -> held ())
                  with
                  | None -> error 404 "Resource not found"
                  | Some answered -> json 200 answered)
              | "/resources/{id}/content"
                when not
                       (Hashtbl.mem resources (id ())
                       || Hashtbl.mem descriptions (id ())) ->
                  error ~code:"resource" 404 ("Resource not found: " ^ id ())
              | "/resources/{id}/content" -> (
                  let not_held () =
                    error ~code:"representation" 404
                      ("Resource representation not found: " ^ id ())
                  and give ~varies ((stored, bytes) as file) =
                    Option.iter (fun told -> told (id ())) mode.once_read;
                    let length = String.length bytes in
                    let served status headers body =
                      let reply : Serve.reply =
                        {
                          status;
                          headers =
                            [
                              ("content-type", stored.media_type);
                              ( "content-location",
                                "?checksum=" ^ recorded_checksum file );
                              ("accept-ranges", "bytes");
                            ]
                            @ (if varies then [ ("vary", "Accept") ] else [])
                            @ headers;
                          body;
                        }
                      in
                      if Hashtbl.mem mode.answered_in_part (id ()) then
                        Serve.Partly (reply, String.length body / 2)
                      else
                        match Hashtbl.find_opt mode.answered_slowly (id ()) with
                        | Some pause -> Slowly (reply, pause)
                        | None -> answer reply
                    in
                    match Byte_range.asked ~length request.headers with
                    | Whole -> served 200 [] bytes
                    | Part (first, last) ->
                        served 206
                          [
                            ( "content-range",
                              Byte_range.of_part ~length first last );
                          ]
                          (String.sub bytes first (last - first + 1))
                    | Not_satisfiable ->
                        json 416
                          ~headers:
                            [ ("content-range", Byte_range.of_none ~length) ]
                          (Byte_range.refusal ~length)
                  in
                  let display =
                    Option.bind (Hashtbl.find_opt resources (id ())) bytes_of
                  in
                  match List.assoc_opt "checksum" request.query with
                  | Some values -> (
                      match held (id ()) (String.concat "," values) with
                      | Some file -> give ~varies:false file
                      | None -> not_held ())
                  | None -> (
                      match
                        Accept.answer
                          ~rel:(fun (stored, _) -> stored.rel)
                          ~media_type:(fun (stored, _) -> stored.media_type)
                          (Accept.lines_of request.headers)
                          (if display = None then [] else shown (id ()))
                      with
                      | File file -> give ~varies:true file
                      | Description -> (
                          match Hashtbl.find_opt descriptions (id ()) with
                          | None ->
                              failwith
                                ("the case gives the stand-in no description \
                                  of " ^ id ())
                          | Some description ->
                              answer
                                {
                                  status = 200;
                                  headers =
                                    [
                                      ( "content-type",
                                        "application/ld+json; charset=utf-8" );
                                      ("vary", "Accept");
                                    ];
                                  body = Yojson.Safe.to_string description;
                                })
                      | Not_acceptable code ->
                          let name = Accept.refusal code in
                          json (Protocol.archivist_error name).status
                            (Protocol.archivist_error_body name
                               [ ("id", id ()) ])
                      | No_content -> not_held ()))
              | "/events/resources/{resourceId}" -> (
                  match
                    Option.bind (List.assoc_opt "fromSequence" request.query)
                      (function
                      | v :: _ -> int_of_string_opt v
                      | [] -> None)
                  with
                  | Some from when from >= 1 -> (
                      if mode.replay_delay > 0. then Run.sleep mode.replay_delay;
                      if mode.replay_fails = Some (id ()) then
                        error 500 "event read failed"
                      else
                        match mode.replay_answer with
                        | Some body -> json 200 body
                        | None ->
                            let stream =
                              Option.value ~default:[]
                                (Hashtbl.find_opt events (id ()))
                            in
                            let sequence event =
                              match
                                Protocol.at event
                                  [ "metadata"; "sequenceNumber" ]
                              with
                              | Some (`Int n) -> n
                              | _ ->
                                  failwith
                                    "a stored event with no sequenceNumber"
                            in
                            let page =
                              List.filteri
                                (fun at _ -> at < events_per_answer)
                                (List.filter
                                   (fun e -> sequence e >= from)
                                   stream)
                            in
                            json 200
                              (`Assoc
                                 [
                                   ("events", `List page);
                                   ( "lastSequence",
                                     `Int
                                       (List.fold_left
                                          (fun last e -> max last (sequence e))
                                          0 stream) );
                                 ]))
                  | _ -> error 400 "integer fromSequence >= 1 is required")
              | _ ->
                  Dynarray.add_last violations
                    (Printf.sprintf
                       "the stand-in Archivist serves no %s %s, which the \
                        gateway called"
                       request.meth template);
                  Serve.Reply
                    (Serve.json_reply 500
                       (`Assoc
                          [ ("error", `String "not served by the stand-in") ])))
        )
  in
  let server = Serve.start handler in
  {
    server;
    host = "127.0.0.1";
    port = server.port;
    calls;
    violations;
    content;
    resources;
    beside;
    events;
    descriptions;
    annotations;
    uploads;
    additions;
    said;
    conversations;
    runs;
    mode;
  }

let close t = t.server.stop ()

(* What the stand-in recorded of the upload it answered with [resource_id], be
   it a resource's, a message's or a given text's: its fields, its file, the
   files beside that one, what its form said that its route does not take, and
   whom the gateway named. *)
let recorded_upload t resource_id =
  match
    Dynarray.find_opt
      (fun (u : upload) -> u.resource_id = resource_id)
      t.uploads
  with
  | Some { fields; file; further; strays; principal; _ } ->
      Some (fields, file, further, strays, principal)
  | None ->
      Option.map
        (fun { said_fields; said_file; said_strays; said_by; _ } ->
          (said_fields, said_file, [], said_strays, said_by))
        (Dynarray.find_opt (fun said -> said.said_id = resource_id) t.said)

(* A persisted event as the record stores it, for replay. *)
let stored_event ?(payload = []) type_ resource_id sequence =
  `Assoc
    [
      ("id", `String (Printf.sprintf "evt-%s-%d" resource_id sequence));
      ("type", `String type_);
      ("timestamp", `String "1970-01-01T00:00:00.000Z");
      ("userId", `String "did:web:record.example:users:someone");
      ("resourceId", `String resource_id);
      ("version", `Int 1);
      ("payload", `Assoc payload);
      ("metadata", `Assoc [ ("sequenceNumber", `Int sequence) ]);
    ]
