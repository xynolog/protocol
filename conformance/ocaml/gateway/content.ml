(* Bytes in and out: POST /resources, POST /resources/{id}/representations,
   the pipe at GET /resources/{id} and its media-token alias, each with a
   checksum and without, whole and by range, the JSON-LD description, and a
   resource's anchored text. The gateway stores nothing and records nothing:
   it forwards an upload to the Archivist, which stores the bytes and records
   the resource, and reads bytes, descriptions and anchored text back from it
   (the stand-in Archivist in harness/archivist_standin.ml). *)

open Xynolog_conformance
open Support
open Case

(* Every byte value, several times: nothing may be decoded, re-encoded or
   trimmed. *)
let every_byte = String.init 1024 (fun i -> Char.chr (i mod 256))

(* The requests an upload and a description once cost the gateway on the
   bus. *)
let requests =
  [ "yield:create"; "yield:clone-create"; "browse:resource-requested" ]

(* A multipart form of [fields], and of [file]'s bytes and media type. *)
let form ?file fields =
  List.map (fun (name, value) -> Call.Field (name, value)) fields
  @
  match file with
  | Some (bytes, media) ->
      [ Call.File { name = "file"; filename = "upload.bin"; media; bytes } ]
  | None -> []

type shared = {
  world : World.t;
  requests : Bus_stream.t;
      (** Hears every request channel an upload or a description could publish.
      *)
}

let make implementations plane =
  let world = plain implementations plane in
  let listener, _ = World.agent world "listener" in
  let requests =
    World.subscribe ~standing:true world listener
      (Bus_stream.subscribe_body ~client_id:(Fresh.uuid ()) ~global:requests ())
  in
  { world; requests }

(* The claims the gateway's last call of [path] to the Archivist carried. *)
let last_call (w : World.t) matches =
  match
    List.find_opt matches (List.rev (Dynarray.to_list w.archivist.calls))
  with
  | Some call -> call
  | None -> failwith "the gateway made no such call of the Archivist"

let checksum bytes = Digestif.SHA256.(to_hex (digest_string bytes))

let last_upload (w : World.t) =
  Dynarray.get w.archivist.uploads (Dynarray.length w.archivist.uploads - 1)

let profile_watcher (w : World.t) =
  World.subscribe w (World.person w "watcher")
    (Bus_stream.subscribe_body ~client_id:(Fresh.uuid ())
       ~global:[ "principal:profile" ] ())

let stamped_by (w : World.t) sub (f : Bus_stream.frame) =
  Protocol.at f.payload [ (Protocol.tables ()).bus_registry.stamps.emitter ]
  = Some (`String (World.person_did w sub))

let read_bytes ?(headers = []) (w : World.t) token id =
  Call.call ~token ~headers (World.origin w) "GET"
    (Protocol.path_of Gateway "GET" "/resources/{id}" [ ("id", id) ])

let upload_whole { world = w; _ } =
  let token =
    World.person w ~claims:[ ("name", `String "Una Uploader") ] "uploader"
  in
  let watcher = profile_watcher w in
  let storage_uri = Printf.sprintf "file://uploads/%s.png" (Fresh.uuid ()) in
  let fields =
    [
      ("name", "Every byte");
      ("format", "image/png");
      ("storageUri", storage_uri);
      ("language", "en");
      ("entityTypes", {|["Person","Place"]|});
      ("sourceResourceId", "res-source");
      ("sourceAnnotationId", "ann-source");
      ("generationPrompt", "a prompt");
      ( "instrument",
        {|[{"name":"a-model","provider":"ollama","settings":{"temperature":0}}]|}
      );
      ( "originatedFrom",
        {|{"address":"https://example.org/pictures","learned":"given"}|} );
      ("jobId", "job-1");
      ("isDraft", "true");
    ]
  in
  let reply =
    World.upload w token (form ~file:(every_byte, "image/png") fields)
  in
  status "the upload" 202 reply;
  conforms "POST" "/resources" reply;
  let recorded = last_upload w in
  Check.equal "the upload's answer"
    (`Assoc [ ("resourceId", `String recorded.resource_id) ])
    (Option.get reply.json);
  Check.that "the Archivist was sent the fields as given"
    (List.sort compare recorded.fields = List.sort compare fields);
  Check.that "the Archivist was sent every byte" (recorded.file = every_byte);
  Check.that "the upload is the uploader's"
    (recorded.principal = World.person_did w "uploader");
  Check.that "a person's upload carries no roles" (recorded.roles = None);
  Check.that "the gateway called the Archivist as itself"
    (azp (last_call w (fun c -> c.meth = "POST" && c.path = "/resources"))
    = Some World.gateway_client);
  let profile =
    Bus_stream.frame watcher "principal:profile"
      ~matches:(stamped_by w "uploader")
  in
  Check.equal "the profile's name" (`String "Una Uploader")
    (Check.at profile.payload [ "name" ]);
  let back = read_bytes w token recorded.resource_id in
  Check.that "the pipe serves every byte back" (back.text = every_byte)

(* A resource's further files travel in the upload that makes it: the gateway
   passes each on, in its order, and what describes them as it came. *)
let upload_with_further_files { world = w; _ } =
  let token = World.person w "uploader" in
  let described =
    {|[{"storageUri":"file://uploads/a.drawing","format":"application/vnd.apple.drawing","rel":"source"},{"storageUri":"file://uploads/a.txt","format":"text/plain","rel":"other"}]|}
  in
  let fields =
    [
      ("name", "With its sources");
      ("format", "image/png");
      ("storageUri", "file://uploads/a.png");
      ("representationFields", described);
    ]
  in
  let further bytes =
    Call.File
      {
        name = "representation";
        filename = "further";
        media = "application/octet-stream";
        bytes;
      }
  in
  let reply =
    World.upload w token
      (form ~file:("the picture", "image/png") fields
      @ [ further every_byte; further "a note" ])
  in
  status "the upload" 202 reply;
  conforms "POST" "/resources" reply;
  let recorded = last_upload w in
  Check.that "the Archivist was sent the fields as given"
    (List.sort compare recorded.fields = List.sort compare fields);
  Check.that "the Archivist was sent the resource's own file"
    (recorded.file = "the picture");
  Check.that "the Archivist was sent the further files, in order"
    (recorded.further = [ every_byte; "a note" ])

let added = "/resources/{id}/representations"

let addition_fields () =
  [
    ("format", "application/vnd.apple.drawing");
    ("rel", "source");
    ("storageUri", Printf.sprintf "file://uploads/%s.drawing" (Fresh.uuid ()));
    ("instrument", {|[{"name":"A pencil"}]|});
  ]

let drawn = (every_byte, "application/vnd.apple.drawing")

let addition_whole { world = w; _ } =
  let id = "res-" ^ Fresh.uuid () in
  let key = Fresh.uuid () in
  let token = World.person w "adder" in
  let fields = addition_fields () in
  let reply = World.add ~key w token id (form ~file:drawn fields) in
  status "the addition" 202 reply;
  conforms "POST" added reply;
  Check.like "the representation"
    (`Assoc
       [
         ( "representation",
           `Assoc
             [
               ("checksum", `String (checksum every_byte));
               ("rel", `String "source");
             ] );
       ])
    (Option.get reply.json);
  let sent =
    Dynarray.get w.archivist.additions
      (Dynarray.length w.archivist.additions - 1)
  in
  Check.that "the Archivist was told the resource" (sent.added_to = id);
  Check.that "the Archivist was sent the fields as given"
    (List.sort compare sent.added_fields = List.sort compare fields);
  Check.that "the Archivist was sent every byte" (sent.added_file = every_byte);
  Check.that "the addition is the adder's"
    (sent.added_by = World.person_did w "adder");
  Check.that "the Archivist was sent the key as it came" (sent.added_under = key);
  Check.that "the gateway called the Archivist as itself"
    (azp
       (last_call w (fun c ->
            c.meth = "POST"
            && c.path = Printf.sprintf "/resources/%s/representations" id))
    = Some World.gateway_client)

let pipe_verbatim { world = w; _ } =
  let id = "res-" ^ Fresh.uuid () in
  Hashtbl.replace w.archivist.resources id
    (Archivist_standin.display ("file://" ^ id) "text/plain; charset=iso-8859-1");
  Hashtbl.replace w.archivist.content ("file://" ^ id) every_byte;
  let token = World.person w "reader" in
  let reply =
    read_bytes ~headers:[ ("accept", "application/ld+json") ] w token id
  in
  status "the pipe" 200 reply;
  conforms "GET" "/resources/{id}" reply;
  Check.that "the pipe serves the bytes verbatim" (reply.text = every_byte);
  Check.equal "its content type" (`String "text/plain; charset=iso-8859-1")
    (`String (Option.get (Http.Header.get reply.headers "content-type")));
  Check.equal "its link"
    (`String
       (Printf.sprintf
          {|</resources/%s/jsonld>; rel="describedby"; type="application/ld+json"|}
          id))
    (`String (Option.get (Http.Header.get reply.headers "link")));
  Check.that "the gateway read the bytes as itself"
    (azp
       (last_call w (fun c ->
            c.path = Printf.sprintf "/resources/%s/content" id))
    = Some World.gateway_client)

(* A GET of [template] with its id filled by [id], encoded. *)
let get ?token (w : World.t) template id =
  Call.call ?token (World.origin w) "GET"
    (Protocol.path_of Gateway "GET" template [ ("id", id) ])

let store ?(bytes = every_byte) (w : World.t) id media_type =
  Hashtbl.replace w.archivist.resources id
    (Archivist_standin.display ("file://" ^ id) media_type);
  Hashtbl.replace w.archivist.content ("file://" ^ id) bytes

(* An anchored text is added by the same path as any other file. What it is
   refused for is the Archivist's to say, in the Archivist's own words. *)
let anchored_text_added { world = w; _ } =
  let id = "res-" ^ Fresh.uuid () in
  let token = World.person w "adder" in
  store w id "application/pdf";
  let read words fields =
    World.add w token id
      (form
         ~file:(Page_anchored_text.saying words, Page_anchored_text.media_type)
         fields)
  in
  let stated ?replaces content =
    Page_anchored_text.stated ?replaces (checksum content)
  in
  let first = read "a fox" (stated every_byte) in
  status "an anchored text" 202 first;
  conforms "POST" added first;
  Check.like "the anchored text"
    (`Assoc
       [
         ( "representation",
           `Assoc
             [
               ("rel", `String Page_anchored_text.rel);
               ("contentChecksum", `String (checksum every_byte));
             ] );
       ])
    (Option.get first.json);
  List.iter
    (fun (what, reply, name, fill) ->
      status what 409 reply;
      conforms "POST" added reply;
      Check.equal (what ^ ": the error")
        (Check.at (Protocol.archivist_error_body name fill) [ "error" ])
        (`String (error_of reply)))
    [
      ( "one read from other content",
        read "a fax" (stated "another paper"),
        "representation-text-of-other-content",
        [] );
      ( "one that names none in its place",
        read "a fax" (stated every_byte),
        "representation-text-replaced",
        [ ("checksum", checksum (Page_anchored_text.saying "a fox")) ] );
    ]

let media_token (w : World.t) token id =
  text_member "token"
    (Call.call ~token
       ~json:(`Assoc [ ("resourceId", `String id) ])
       (World.origin w) "POST"
       (Protocol.path Gateway "POST" "/api/tokens/media"))

(* Each way the bytes of the resource [id] are read: by each route, and by
   the alias with a media token alone. The route, and a read by it that
   carries [headers] and asks for [query]. *)
let ways_to_read (w : World.t) id =
  let token = World.person w "reader" in
  let media = media_token w token id in
  List.map
    (fun (template, token, own) ->
      ( template,
        fun ~headers query ->
          let query =
            List.map (fun (name, value) -> (name, [ value ])) (query @ own)
          in
          Call.call ?token ~headers (World.origin w) "GET"
            (Protocol.path_of Gateway "GET" template [ ("id", id) ]
            ^ if query = [] then "" else "?" ^ Uri.encoded_of_query query) ))
    [
      ("/resources/{id}", Some token, []);
      ("/api/resources/{id}", Some token, []);
      ("/api/resources/{id}", None, [ ("token", media) ]);
    ]

let calls_since (w : World.t) asked =
  List.filteri (fun at _ -> at >= asked) (Dynarray.to_list w.archivist.calls)

(* Each way to read the bytes of [id], asked for with [headers] and [query],
   is a 404 that says [message]. *)
let not_found_each_way what ?(headers = []) w id query message =
  List.iter
    (fun (template, read) ->
      let what = Printf.sprintf "%s: %s" template what in
      let reply = read ~headers query in
      status what 404 reply;
      conforms "GET" template reply;
      Check.equal what
        (`String (Protocol.message_text message))
        (`String (error_of reply)))
    (ways_to_read w id)

let small_upload ?(extra = []) () =
  form ~file:("x", "text/plain")
    ([
       ("name", "n");
       ("format", "text/plain");
       ("storageUri", "file://uploads/" ^ Fresh.uuid ());
     ]
    @ extra)

let worker_upload { world = w; _ } =
  let watcher = profile_watcher w in
  List.iter
    (fun (who, roles) ->
      let uploader, did = World.agent w ~roles ("uploads-as-" ^ who) in
      let reply =
        World.upload w uploader
          (form
             ~file:("# generated", "text/markdown")
             [
               ("name", "Generated");
               ("format", "text/markdown");
               ( "storageUri",
                 Printf.sprintf "file://uploads/%s.md" (Fresh.uuid ()) );
               ("jobId", "job-2");
             ])
      in
      status (who ^ "'s upload") 202 reply;
      let recorded = last_upload w in
      Check.that (who ^ "'s upload is its own") (recorded.principal = did);
      (* The roles its account holds, as its token carries them. *)
      Check.equal
        ("the roles the record is told of " ^ who)
        (`String (String.concat "," roles))
        (match recorded.roles with Some r -> `String r | None -> `Null))
    [
      ("a-worker", Protocol.worker_roles ());
      ( "a-holder-of-two-roles",
        [ Protocol.service_role (); Protocol.worker_role () ] );
    ];
  Bus_stream.quiet watcher "principal:profile" 0.5

let malformed_upload { world = w; _ } =
  let token = World.person w "uploader" in
  let bytes = ("x", "text/plain") in
  List.iter
    (fun (why, parts, names) ->
      let reply = World.upload w token parts in
      status why 400 reply;
      conforms "POST" "/resources" reply;
      Check.that
        (Printf.sprintf "%s: the error names /%s/: %s" why names reply.text)
        (Check.matches_re names (error_of reply)))
    [
      ( "no name",
        form ~file:bytes
          [ ("format", "text/plain"); ("storageUri", "file://a") ],
        "name" );
      ( "no file",
        form
          [
            ("name", "n"); ("format", "text/plain"); ("storageUri", "file://a");
          ],
        "file" );
      ( "an unsupported media type",
        form ~file:bytes
          [
            ("name", "n");
            ("format", "application/x-conformance");
            ("storageUri", "file://a");
          ],
        {|application\/x-conformance|} );
    ]

let refused_upload { world = w; _ } =
  let watcher = profile_watcher w in
  let token =
    World.person w
      ~claims:[ ("name", `String "Rhea Refused") ]
      "refused-uploader"
  in
  List.iter
    (fun (code, reason) ->
      with_mode
        ~set:(fun () -> w.archivist.mode.refuse_uploads <- Some (code, reason))
        ~reset:(fun () -> w.archivist.mode.refuse_uploads <- None)
        (fun () ->
          let reply = World.upload w token (small_upload ()) in
          status reason code reply;
          conforms "POST" "/resources" reply;
          Check.equal "the error" (`String reason) (`String (error_of reply))))
    [
      (409, "Another file is at this storage URI: file://a.drawing");
      (500, "a worker-role emitter must cite the job it fulfils");
    ];
  with_mode
    ~set:(fun () -> w.archivist.mode.refuses_gateway <- true)
    ~reset:(fun () -> w.archivist.mode.refuses_gateway <- false)
    (fun () ->
      let unavailable = World.upload w token (small_upload ()) in
      status "an upload the Archivist cannot take" 503 unavailable;
      conforms "POST" "/resources" unavailable);
  Bus_stream.quiet watcher "principal:profile" 0.5
    ~matches:(stamped_by w "refused-uploader")

let addition_refused { world = w; _ } =
  let token = World.person w "adder" in
  let id = "res-" ^ Fresh.uuid () in
  let add ?(fields = addition_fields ()) () =
    World.add w token id (form ~file:drawn fields)
  in
  let refused what expected (reply : Call.reply) =
    status what expected reply;
    conforms "POST" added reply
  in
  List.iter
    (fun missing ->
      let reply =
        add ~fields:(List.remove_assoc missing (addition_fields ())) ()
      in
      refused ("without " ^ missing) 400 reply;
      Check.that
        (Printf.sprintf "the error names %s: %s" missing reply.text)
        (Check.matches_re missing (error_of reply)))
    [ "format"; "rel"; "storageUri" ];
  refused "without a file" 400
    (World.add w token id (form (addition_fields ())));
  (* The Archivist's own word on what it cannot add, under the status it
     gave it. *)
  List.iter
    (fun (code, reason) ->
      with_mode
        ~set:(fun () ->
          w.archivist.mode.refuse_additions <- Some (code, reason))
        ~reset:(fun () -> w.archivist.mode.refuse_additions <- None)
        (fun () ->
          let reply = add () in
          refused reason code reply;
          Check.equal "the error" (`String reason) (`String (error_of reply))))
    [
      (400, "Unsupported media type: application/x-conformance");
      (404, "Resource not found");
      (409, "Another file is at this storage URI: file://a.drawing");
      (500, "the disk is full");
    ];
  with_mode
    ~set:(fun () -> w.archivist.mode.refuses_gateway <- true)
    ~reset:(fun () -> w.archivist.mode.refuses_gateway <- false)
    (fun () -> refused "the Archivist cannot take it" 503 (add ()));
  (* What names no resource, and what comes from nobody, asks the Archivist
     nothing. *)
  let asked = Dynarray.length w.archivist.calls in
  refused "an id that is not one" 404
    (World.add w token "not an id" (form ~file:drawn (addition_fields ())));
  refused "no such token" 401
    (World.add w "not-a-token" id (form ~file:drawn (addition_fields ())));
  Check.equal "the Archivist's calls" (`List [])
    (`List
       (List.map
          (fun (c : Archivist_standin.call) -> `String c.path)
          (calls_since w asked)))

let pipe_by_checksum { world = w; _ } =
  let id = "res-" ^ Fresh.uuid () in
  store w id "image/png";
  let source = "the strokes of it" in
  Hashtbl.replace w.archivist.beside id
    [
      {
        storage_uri = "file://beside-" ^ id;
        media_type = "text/plain";
        rel = "source";
        language = None;
        instrument = None;
        read_from = None;
        by = None;
      };
    ];
  Hashtbl.replace w.archivist.content ("file://beside-" ^ id) source;
  let serves what bytes content_type =
    List.iter
      (fun (template, read) ->
        let reply = read ~headers:[] [ ("checksum", checksum bytes) ] in
        status what 200 reply;
        conforms "GET" template reply;
        Check.that (what ^ ": its bytes") (reply.Call.text = bytes);
        Check.equal
          (what ^ ": its content type")
          (`String content_type)
          (`String (required_header "content-type" reply)))
      (ways_to_read w id)
  in
  serves "the display, by its checksum" every_byte "image/png";
  serves "the source, by its checksum" source "text/plain";
  List.iter
    (fun (what, asked) ->
      not_found_each_way what w id
        [ ("checksum", asked) ]
        "representation-not-found")
    [
      ("a checksum no representation has", checksum "other bytes");
      ("what is no checksum", "strokes & more");
      ("an empty checksum", "");
    ]

let pipe_for_a_worker { world = w; _ } =
  let id = "res-" ^ Fresh.uuid () in
  store w id "text/markdown";
  let worker, _ = World.worker w "reading-model" in
  let reply = read_bytes w worker id in
  status "the pipe, for a worker" 200 reply;
  conforms "GET" "/resources/{id}" reply;
  Check.that "the pipe serves the bytes verbatim" (reply.text = every_byte);
  Check.equal "its content type" (`String "text/markdown")
    (`String (required_header "content-type" reply));
  (* The Archivist is asked by the gateway, as itself: the worker shows the
     Archivist nothing, and needs no address for it. *)
  Check.that "the gateway read the bytes as itself"
    (azp
       (last_call w (fun c ->
            c.path = Printf.sprintf "/resources/%s/content" id))
    = Some World.gateway_client)

let pipe_not_found { world = w; _ } =
  let without_bytes = "res-" ^ Fresh.uuid () in
  Hashtbl.replace w.archivist.resources without_bytes
    (Archivist_standin.display ("file://" ^ without_bytes) "text/plain");
  not_found_each_way "no such resource" w
    ("res-" ^ Fresh.uuid ())
    [] "resource-not-found";
  not_found_each_way "a resource with no bytes" w without_bytes []
    "representation-not-found"

let every_read =
  [
    "/resources/{id}";
    "/resources/{id}/jsonld";
    "/resources/{id}/annotations";
    "/resources/{id}/anchored-text";
  ]

let paths_called calls =
  `List (List.map (fun (c : Archivist_standin.call) -> `String c.path) calls)

let not_an_id { world = w; _ } =
  let token = World.person w "reader" in
  let kind = Protocol.identifiers "ResourceId" in
  (* Left out: the empty string, . and .., which a URL parser resolves before
     the request is sent, so they reach no route. *)
  let named =
    List.filter_map
      (fun (r : Xynolog_protocol.Tables.Identifiers_kinds.accepts_item) ->
        if List.mem r.id [ ""; "."; ".." ] then None
        else Some (Protocol.uri_component r.id, Some r.id, r.why))
      kind.refuses
    @ [ ("%FF", None, "bytes that are no text at all") ]
  in
  List.iter
    (fun (segment, id, why) ->
      (* Stored under that very name, so an answer other than 404 would be its
         bytes. *)
      Option.iter
        (fun id ->
          Hashtbl.replace w.archivist.resources id
            (Archivist_standin.display ("file://" ^ segment) "text/plain");
          Hashtbl.replace w.archivist.content ("file://" ^ segment) "bytes";
          Hashtbl.replace w.archivist.descriptions id
            (`Assoc
               [
                 ( "resource",
                   `Assoc
                     [
                       ("@context", `String "https://schema.org/");
                       ("@id", `String "res-stored");
                       ("name", `String "Stored");
                       ("representations", `List []);
                     ] );
                 ("annotations", `List []);
               ]);
          Hashtbl.replace w.archivist.annotations id (fun () ->
              Some (`Assoc [ ("annotations", `List []); ("total", `Int 0) ]));
          Hashtbl.replace w.archivist.anchored_texts id (fun () ->
              `Assoc [ ("kind", `String "no-map") ]))
        id;
      let asked = Dynarray.length w.archivist.calls in
      List.iter
        (fun path ->
          let what = Printf.sprintf "%s with %s: %s" path segment why in
          let reply =
            Call.call ~token (World.origin w) "GET"
              (Protocol.fill_template
                 (Protocol.path Gateway "GET" path)
                 [ ("id", segment) ])
          in
          status what 404 reply;
          match Call.non_conformance Gateway "GET" path reply with
          | [] -> ()
          | problems -> failwith (what ^ ": " ^ String.concat "; " problems))
        (every_read @ [ "/api/resources/{id}" ]);
      Check.equal
        (Printf.sprintf "%s: %s: the Archivist's calls" segment why)
        (`List [])
        (paths_called (calls_since w asked)))
    named

let cannot_serve { world = w; _ } =
  let token = World.person w "reader" in
  with_mode
    ~set:(fun () -> w.archivist.mode.refuses_gateway <- true)
    ~reset:(fun () -> w.archivist.mode.refuses_gateway <- false)
    (fun () ->
      List.iter
        (fun path ->
          let reply = get ~token w path ("res-" ^ Fresh.uuid ()) in
          status path 503 reply;
          conforms "GET" path reply)
        every_read)

let methods_and_paths calls =
  `List
    (List.map
       (fun (c : Archivist_standin.call) -> `String (c.meth ^ " " ^ c.path))
       calls)

(* The gateway's reads of a resource's bytes, asked for with [headers],
   while the Archivist closes the next [hang_ups] connections unanswered. *)
let read_met_by_hang_ups ?headers (w : World.t) hang_ups =
  let id = "res-" ^ Fresh.uuid () in
  store w id "text/plain";
  let token = World.person w "reader" in
  let asked = Dynarray.length w.archivist.calls in
  with_mode
    ~set:(fun () -> w.archivist.mode.hangs_up <- hang_ups)
    ~reset:(fun () -> w.archivist.mode.hangs_up <- 0)
    (fun () ->
      let reply = read_bytes ?headers w token id in
      conforms "GET" "/resources/{id}" reply;
      (reply, calls_since w asked, id))

let two_reads id =
  let read = `String (Printf.sprintf "GET /resources/%s/content" id) in
  `List [ read; read ]

let sent_once_more { world = w; _ } =
  let reply, reads, id = read_met_by_hang_ups w 1 in
  status "a read met by one close" 200 reply;
  Check.that "the bytes are served whole" (reply.text = every_byte);
  Check.equal "the reads" (two_reads id) (methods_and_paths reads);
  let range = "bytes=100-199" in
  let reply, reads, id =
    read_met_by_hang_ups ~headers:[ ("range", range) ] w 1
  in
  Byte_range.holds "a range met by one close" ~media_type:"text/plain"
    ~bytes:every_byte
    (Part (100, 199))
    reply;
  Check.equal "the reads of a range" (two_reads id) (methods_and_paths reads);
  Check.that "each asks for the range"
    (List.for_all
       (fun (c : Archivist_standin.call) ->
         Http.Header.get c.headers "range" = Some range)
       reads)

let not_again { world = w; _ } =
  let reply, reads, id = read_met_by_hang_ups w 2 in
  status "a read met by two closes" 503 reply;
  Check.equal "its error"
    (`String (Protocol.message_text "content-store-unavailable"))
    (`String (error_of reply));
  Check.equal "the reads" (two_reads id) (methods_and_paths reads)

let ranges { world = w; _ } =
  let id = "res-" ^ Fresh.uuid () in
  store ~bytes:Byte_range.bytes w id "video/mp4";
  List.iter
    (fun (template, read) ->
      List.iter
        (fun (why, headers, answer) ->
          let what = Printf.sprintf "%s: %s" template why in
          let asked = Dynarray.length w.archivist.calls in
          let reply = read ~headers [] in
          conforms "GET" template reply;
          Byte_range.holds what ~media_type:"video/mp4" ~bytes:Byte_range.bytes
            answer reply;
          match calls_since w asked with
          | [ call ] ->
              List.iter
                (fun name ->
                  Check.that
                    (Printf.sprintf "%s: the Archivist's %s is as it came" what
                       name)
                    (Http.Header.get call.headers name
                    = List.assoc_opt name headers))
                [ "range"; "if-range" ]
          | calls ->
              failwith
                (Printf.sprintf "%s: the Archivist was asked %d times" what
                   (List.length calls)))
        Byte_range.cases)
    (ways_to_read w id)

let large_ranges { world = w; _ } =
  let id = "res-" ^ Fresh.uuid () in
  let bytes = Lazy.force Byte_range.large in
  store ~bytes w id "video/mp4";
  Eio.Fiber.List.iter
    (fun (template, read) ->
      Eio.Fiber.List.iter
        (fun (why, headers, answer) ->
          let reply = read ~headers [] in
          conforms "GET" template reply;
          Byte_range.holds
            (Printf.sprintf "%s: %s" template why)
            ~media_type:"video/mp4" ~bytes answer reply)
        Byte_range.large_cases)
    (ways_to_read w id)

let refused_whole { world = w; _ } =
  let id = "res-" ^ Fresh.uuid () in
  store w id "video/mp4";
  let headers = [ ("range", "bytes=5000-") ] in
  not_found_each_way "no such resource" ~headers w
    ("res-" ^ Fresh.uuid ())
    [] "resource-not-found";
  not_found_each_way "a checksum it has none of" ~headers w id
    [ ("checksum", checksum "other bytes") ]
    "representation-not-found";
  let asked = Dynarray.length w.archivist.calls in
  List.iter
    (fun template ->
      let reply =
        Call.call ~headers (World.origin w) "GET"
          (Protocol.path_of Gateway "GET" template [ ("id", id) ])
      in
      status template 401 reply;
      conforms "GET" template reply)
    [ "/resources/{id}"; "/api/resources/{id}" ];
  Check.equal "the Archivist's calls" (`List [])
    (paths_called (calls_since w asked))

let range_of_one_content { world = w; _ } =
  let id = "res-" ^ Fresh.uuid () in
  let bytes = Byte_range.bytes and media_type = "audio/mpeg" in
  store ~bytes w id media_type;
  let headers = [ ("range", "bytes=512-") ]
  and named = [ ("checksum", checksum bytes) ] in
  List.iter
    (fun (template, read) ->
      Byte_range.holds template ~media_type ~bytes
        (Part (512, 1023))
        (read ~headers named))
    (ways_to_read w id);
  store w id media_type;
  not_found_each_way "the content it had" ~headers w id named
    "representation-not-found"

(* A player that goes to another place leaves the read it was making. *)
let left_part_way { world = w; _ } =
  let id = "res-" ^ Fresh.uuid () in
  store ~bytes:Byte_range.bytes w id "video/mp4";
  Hashtbl.replace w.archivist.mode.answered_in_part id ();
  let token = World.person w "reader" in
  let asked = Dynarray.length w.archivist.calls in
  Eio.Switch.run (fun sw ->
      let response, _ =
        Call.exchange ~sw
          ~headers:
            [ ("authorization", "Bearer " ^ token); ("range", "bytes=0-") ]
          "GET"
          (World.origin w
          ^ Protocol.path_of Gateway "GET" "/resources/{id}" [ ("id", id) ])
      in
      Check.equal "the status of the read it left" (`Int 206)
        (`Int (Http.Status.to_int (Http.Response.status response))));
  match calls_since w asked with
  | [ call ] ->
      Run.eventually "the gateway to leave its read of the Archivist" 5.0
        (fun () -> if call.abandoned () then Some () else None)
  | calls ->
      failwith
        (Printf.sprintf "the Archivist was asked %d times" (List.length calls))

let upload_not_resent { world = w; _ } =
  let token = World.person w "uploader" in
  let asked = Dynarray.length w.archivist.calls in
  let recorded = Dynarray.length w.archivist.uploads in
  with_mode
    ~set:(fun () -> w.archivist.mode.hangs_up <- 1)
    ~reset:(fun () -> w.archivist.mode.hangs_up <- 0)
    (fun () ->
      let reply = World.upload w token (small_upload ()) in
      status "an upload met by a close" 503 reply;
      conforms "POST" "/resources" reply);
  Check.equal "the Archivist's calls"
    (`List [ `String "POST /resources" ])
    (methods_and_paths (calls_since w asked));
  Check.that "nothing more was recorded"
    (Dynarray.length w.archivist.uploads = recorded)

let description_whole { world = w; _ } =
  let id = "res-" ^ Fresh.uuid () in
  let description =
    `Assoc
      [
        ( "resource",
          `Assoc
            [
              ("@context", `String "https://schema.org/");
              ("@id", `String id);
              ("name", `String "Described");
              ( "representations",
                `List
                  [
                    `Assoc
                      [
                        ("mediaType", `String "text/plain");
                        ("rel", `String "display");
                      ];
                  ] );
            ] );
        ("annotations", `List []);
      ]
  in
  Hashtbl.replace w.archivist.descriptions id description;
  let token = World.person w "reader" in
  let reply = get ~token w "/resources/{id}/jsonld" id in
  status "the description" 200 reply;
  conforms "GET" "/resources/{id}/jsonld" reply;
  Check.that "its content type is JSON-LD"
    (Check.matches_re {|^application\/ld\+json|}
       (required_header "content-type" reply));
  Check.equal "the description" description (Option.get reply.json)

let annotations_passed_through { world = w; _ } =
  let id = "res-" ^ Fresh.uuid () in
  let held = `Assoc [ ("annotations", `List []); ("total", `Int 0) ] in
  Hashtbl.replace w.archivist.annotations id (fun () -> Some held);
  let token = World.person w "reader" in
  let reply = get ~token w "/resources/{id}/annotations" id in
  status "the annotations" 200 reply;
  conforms "GET" "/resources/{id}/annotations" reply;
  Check.equal "its content type" (`String "application/json")
    (`String (required_header "content-type" reply));
  Check.equal "its cache-control" (`String "no-cache")
    (`String (required_header "cache-control" reply));
  Check.equal "the annotations" held (Option.get reply.json);
  let unknown =
    get ~token w "/resources/{id}/annotations" ("res-" ^ Fresh.uuid ())
  in
  status "an unknown resource's annotations" 404 unknown;
  conforms "GET" "/resources/{id}/annotations" unknown

let description_unknown { world = w; _ } =
  let token = World.person w "reader" in
  let reply = get ~token w "/resources/{id}/jsonld" ("res-" ^ Fresh.uuid ()) in
  status "an unknown resource's description" 404 reply;
  conforms "GET" "/resources/{id}/jsonld" reply

let read_anchored ?token (w : World.t) id =
  get ?token w "/resources/{id}/anchored-text" id

let text_item ~start ~end_ ~page ~y ~width =
  `Assoc
    [
      ("start", `Int start);
      ("end", `Int end_);
      ("page", `Int page);
      ("x", `Int 72);
      ("y", `Int y);
      ("width", `Int width);
      ("height", `Int 12);
    ]

let anchored_verbatim { world = w; _ } =
  let id = "res-" ^ Fresh.uuid () in
  (* Its members in an order of their own, and an emoji: what reading the
     answer and writing it again could change. *)
  let answer =
    `Assoc
      [
        ("kind", `String "extracted");
        ("text", `String "\xf0\x9f\x98\x80 alpha");
        ( "items",
          `List
            [
              text_item ~start:0 ~end_:1 ~page:1 ~y:700 ~width:6;
              text_item ~start:2 ~end_:7 ~page:1 ~y:686 ~width:30;
            ] );
        ("method", `String "ocr");
      ]
  in
  Hashtbl.replace w.archivist.anchored_texts id (fun () -> answer);
  let token = World.person w "reader" in
  let reply = read_anchored ~token w id in
  status "the anchored text" 200 reply;
  conforms "GET" "/resources/{id}/anchored-text" reply;
  Check.that "the answer is the Archivist's, byte for byte"
    (reply.text = Yojson.Safe.to_string answer);
  Check.equal "its content type" (`String "application/json")
    (`String (required_header "content-type" reply));
  Check.equal "its cache-control" (`String "no-cache")
    (`String (required_header "cache-control" reply));
  Check.that "the gateway read it as itself"
    (azp
       (last_call w (fun c ->
            c.path = Printf.sprintf "/resources/%s/anchored-text" id))
    = Some World.gateway_client)

let anchored_each_time { world = w; _ } =
  let id = "res-" ^ Fresh.uuid () in
  let text =
    `Assoc
      [
        ("kind", `String "extracted");
        ("text", `String "alpha");
        ("items", `List [ text_item ~start:0 ~end_:5 ~page:1 ~y:700 ~width:30 ]);
        ("method", `String "pdf-text-layer");
      ]
  in
  let not_yet = `Assoc [ ("kind", `String "not-yet") ] in
  let reads = ref 0 in
  Hashtbl.replace w.archivist.anchored_texts id (fun () ->
      incr reads;
      if !reads = 1 then not_yet else text);
  let token = World.person w "reader" in
  List.iter
    (fun answer ->
      let reply = read_anchored ~token w id in
      status "the anchored text" 200 reply;
      conforms "GET" "/resources/{id}/anchored-text" reply;
      Check.equal "the answer" answer (Option.get reply.json))
    [ not_yet; text ]

let absence_and_decline { world = w; _ } =
  let token = World.person w "reader" in
  let answered id =
    let reply = read_anchored ~token w id in
    status "the anchored text" 200 reply;
    conforms "GET" "/resources/{id}/anchored-text" reply;
    Option.get reply.json
  in
  Check.equal "an unknown resource's anchored text"
    (`Assoc [ ("kind", `String "unknown") ])
    (answered ("res-" ^ Fresh.uuid ()));
  List.iter
    (fun answer ->
      let id = "res-" ^ Fresh.uuid () in
      Hashtbl.replace w.archivist.anchored_texts id (fun () -> answer);
      Check.equal "the Archivist's answer" answer (answered id))
    [
      `Assoc [ ("kind", `String "no-map") ];
      `Assoc [ ("kind", `String "declined"); ("declined", `String "encrypted") ];
    ]

let anchored_fails { world = w; _ } =
  let token = World.person w "reader" in
  with_mode
    ~set:(fun () -> w.archivist.mode.anchored_text_fails <- true)
    ~reset:(fun () -> w.archivist.mode.anchored_text_fails <- false)
    (fun () ->
      let reply = read_anchored ~token w ("res-" ^ Fresh.uuid ()) in
      status "an anchored text whose read fails" 503 reply;
      conforms "GET" "/resources/{id}/anchored-text" reply)

let anchored_needs_a_token { world = w; _ } =
  let id = "res-" ^ Fresh.uuid () in
  Hashtbl.replace w.archivist.anchored_texts id (fun () ->
      `Assoc [ ("kind", `String "no-map") ]);
  let asked = Dynarray.length w.archivist.calls in
  let reply = read_anchored w id in
  status "an anchored text without a token" 401 reply;
  conforms "GET" "/resources/{id}/anchored-text" reply;
  Check.equal "the Archivist's calls" (`List [])
    (paths_called (calls_since w asked))

let anchored_larger_than_the_bus { world = w; _ } =
  (* No emit may be larger than this, so no reply on the bus could carry the
     answer below. *)
  let bus_message_bytes =
    Protocol.limit Gateway "POST" "/bus/emit" "maxBodyBytes"
  in
  (* Plain ASCII, forty lines to a page and one word to a line: each item's
     offsets index its word, and each word's item is more than sixty bytes of
     the answer. *)
  let words =
    List.init
      ((bus_message_bytes + 59) / 60)
      (fun index -> Printf.sprintf "word%d" index)
  in
  let offset = ref 0 in
  let items =
    List.mapi
      (fun index word ->
        let length = String.length word in
        let item =
          text_item ~start:!offset ~end_:(!offset + length)
            ~page:((index / 40) + 1)
            ~y:(700 - (index mod 40 * 14))
            ~width:(length * 6)
        in
        offset := !offset + length + 1;
        item)
      words
  in
  let answer =
    `Assoc
      [
        ("kind", `String "extracted");
        ("text", `String (String.concat " " words));
        ("items", `List items);
        ("method", `String "pdf-text-layer");
      ]
  in
  let stored = Yojson.Safe.to_string answer in
  Check.that "the answer is larger than the largest bus message"
    (String.length stored > bus_message_bytes);
  let id = "res-" ^ Fresh.uuid () in
  Hashtbl.replace w.archivist.anchored_texts id (fun () -> answer);
  let reply = read_anchored ~token:(World.person w "reader") w id in
  status "a large anchored text" 200 reply;
  conforms "GET" "/resources/{id}/anchored-text" reply;
  Check.that
    (Printf.sprintf "it came whole: %d of %d bytes" (String.length reply.text)
       (String.length stored))
    (String.length reply.text = String.length stored);
  Check.that "it came byte for byte" (reply.text = stored)

let no_bus_request { world = w; requests } =
  let token = World.person w "uploader" in
  ignore (World.upload w token (small_upload ()) : Call.reply);
  ignore
    (World.upload w token (small_upload ~extra:[ ("cloneToken", "t") ] ())
      : Call.reply);
  ignore
    (get ~token w "/resources/{id}/jsonld" ("res-" ^ Fresh.uuid ())
      : Call.reply);
  Run.sleep 0.3;
  Check.equal "the requests the gateway published" (`List [])
    (`List
       (List.map
          (fun (f : Bus_stream.frame) -> `String f.channel)
          (Bus_stream.frames requests)))

let tests implementations =
  World.each_plane ~make:(make implementations)
    ~world:(fun { world; _ } -> world)
    ~close:(fun { world; _ } -> World.close world)
    "content"
    [
      case
        "an upload goes to the Archivist whole, named for the uploader, and \
         answers the id it recorded"
        upload_whole;
      case
        "an upload's further files go to the Archivist with it, in order, and \
         what describes them as it came"
        upload_with_further_files;
      case
        "a representation added goes to the Archivist whole, named for the \
         adder, and is answered with what the resource holds"
        addition_whole;
      case
        "a representation that cannot be added is refused as the Archivist \
         refuses it, and one for what is no resource is a 404 it is not asked \
         about"
        addition_refused;
      case
        "an anchored text goes to the Archivist as any representation does, \
         and one it does not take is refused in its words"
        anchored_text_added;
      case
        "an upload carries its uploader's roles to the record, be it one, as a \
         worker's, or two, and a token carrying no name publishes no profile"
        worker_upload;
      case
        "an upload the Archivist finds malformed is a 400 carrying its reason"
        malformed_upload;
      case
        "an upload that cannot be recorded is refused as the Archivist refuses \
         it, and one the Archivist cannot take is a 503 — and neither names \
         its uploader"
        refused_upload;
      case
        "the pipe serves the stored bytes verbatim, with the stored media type \
         and the declared headers"
        pipe_verbatim;
      case
        "the pipe serves a worker's agent the stored bytes, as it serves a \
         person"
        pipe_for_a_worker;
      case
        "a representation is read by its checksum, from the pipe and its media \
         alias, and a checksum the resource has none of is a 404"
        pipe_by_checksum;
      case
        "the pipe, and its media alias to a bearer or to the resource's media \
         token, ask the Archivist for the range they are asked for, as it \
         came, and answer as it answers: the range, the whole, or a 416 with \
         how many bytes there are"
        ranges;
      case "ranges of a large file, asked for at once, are each served whole"
        large_ranges;
      case
        "what refuses the whole refuses a range of it, though none could be \
         served: a 401, for which the Archivist is not asked, and a 404"
        refused_whole;
      case
        "a range of the bytes a checksum names is a 404 once the content is \
         another, not a range of the new"
        range_of_one_content;
      case
        "a read its reader leaves part way is left by the gateway, which reads \
         no more of the Archivist"
        left_part_way;
      case
        "the pipe answers 404 for an unknown resource, and for a resource \
         without bytes"
        pipe_not_found;
      case
        "a path that names what is not a resource's id names no resource: a \
         404, and the Archivist is not asked \
         (definitions/tables/identifiers/kinds.ml)"
        not_an_id;
      case
        "the pipe, the description, the annotations and the anchored text \
         answer 503 when the Archivist cannot serve them"
        cannot_serve;
      case
        "a read the Archivist closed its connection on, unanswered, is sent \
         once more, for the range it asked for, and its answer served"
        sent_once_more;
      case
        "a read is sent once more, not again: a second close unanswered is a \
         503"
        not_again;
      case
        "an upload the Archivist closed its connection on, unanswered, is not \
         sent again: a 503"
        upload_not_resent;
      case "the JSON-LD description is the record's answer, never cached"
        description_whole;
      case
        "a resource's annotations are the record's answer, passed through \
         unread and never cached, and 404 for an unknown resource"
        annotations_passed_through;
      case "the JSON-LD description of an unknown resource is a 404"
        description_unknown;
      case
        "the anchored text is the Archivist's answer, byte for byte, never \
         cached, and asked for as the gateway itself"
        anchored_verbatim;
      case
        "the anchored text is read from the Archivist each time it is asked \
         for: not-yet, and then the text"
        anchored_each_time;
      case
        "an absence and a decline are answers, not errors: unknown for a \
         resource the Archivist does not hold, and what it answers for one it \
         does"
        absence_and_decline;
      case "the anchored text answers 503 when the Archivist's read of it fails"
        anchored_fails;
      case
        "the anchored text is refused without a token: a 401, and the \
         Archivist is not asked"
        anchored_needs_a_token;
      case
        "an anchored text larger than the largest bus message comes through \
         whole"
        anchored_larger_than_the_bus;
      case
        "the gateway makes no bus request of its own: an upload and a \
         description ask the Archivist over HTTP"
        no_bus_request;
    ]
