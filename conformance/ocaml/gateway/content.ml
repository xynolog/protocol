(* Bytes in and out: POST /resources, POST /resources/{id}/representations,
   the pipe at GET /resources/{id} and its media-token alias, each with a
   checksum and by its `Accept`, whole and by range, the JSON-LD description it
   answers too, and a resource's annotations. The gateway stores nothing and
   records nothing: it forwards an upload to the Archivist, which stores the
   bytes and records the resource, and reads bytes, descriptions and annotations
   back from it (the stand-in Archivist in harness/archivist_standin.ml). *)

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

let checksum = Archivist_standin.sha256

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

(* [reply] must say this of how long it may be kept, or nothing. *)
let kept what expected reply =
  Check.equal
    (what ^ ": its cache-control")
    expected
    (Accept.header reply "cache-control")

let kept_unasked = `String "private, max-age=31536000, immutable"
let asked_again = `String "private, no-cache"

(* [reply] must say which representation it is, by its [checksum], and how long
   it may be kept: for good, where the read [named] that checksum. *)
let says_which what ~named checksum reply =
  Accept.says_which what ~named checksum reply;
  kept what (if named then kept_unasked else asked_again) reply

let pipe_verbatim { world = w; _ } =
  let id = "res-" ^ Fresh.uuid () in
  Hashtbl.replace w.archivist.resources id
    (Archivist_standin.display ("file://" ^ id) "text/plain; charset=iso-8859-1");
  Hashtbl.replace w.archivist.content ("file://" ^ id) every_byte;
  let token = World.person w "reader" in
  let reply = read_bytes w token id in
  status "the pipe" 200 reply;
  conforms "GET" "/resources/{id}" reply;
  says_which "the pipe" ~named:false (checksum every_byte) reply;
  Check.that "the pipe serves the bytes verbatim" (reply.text = every_byte);
  Check.equal "its content type" (`String "text/plain; charset=iso-8859-1")
    (`String (Option.get (Http.Header.get reply.headers "content-type")));
  Check.that "the gateway read the bytes as itself"
    (azp
       (last_call w (fun c ->
            c.path = Printf.sprintf "/resources/%s/content" id))
    = Some World.gateway_client)

(* A GET of [template] with its id filled by [id], encoded. *)
let get ?token (w : World.t) template id =
  Call.call ?token (World.origin w) "GET"
    (Protocol.path_of Gateway "GET" template [ ("id", id) ])

(* [path], asked [query]. *)
let asking path = function
  | [] -> path
  | query ->
      path ^ "?"
      ^ Uri.encoded_of_query
          (List.map (fun (name, value) -> (name, [ value ])) query)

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
      status what (Protocol.archivist_error name).status reply;
      conforms "POST" added reply;
      Check.equal (what ^ ": the error")
        (Check.at (Protocol.archivist_error_body name fill) [ "error" ])
        (`String (error_of reply)))
    [
      ( "one read from content the resource never had",
        read "a fax" (stated "another paper"),
        "representation-text-of-other-content",
        [] );
      ( "one that names none in its place",
        read "a fax" (stated every_byte),
        "representation-text-replaced",
        [ ("checksum", checksum (Page_anchored_text.saying "a fox")) ] );
    ]

(* A text made for a job goes to the Archivist with the job and the attempt it
   cites, by which it is judged there. *)
let anchored_text_for_a_job { world = w; _ } =
  let id = "res-" ^ Fresh.uuid () in
  store w id "application/pdf";
  let token, did = World.agent w ~roles:[] "reads-files" in
  let cited = [ ("jobId", "job-2"); ("attempt", "1") ] in
  let add () =
    World.add w token id
      (form
         ~file:(Page_anchored_text.saying "a fox", Page_anchored_text.media_type)
         (cited @ Page_anchored_text.stated (checksum every_byte)))
  in
  let reply = add () in
  status "an anchored text for a job" 202 reply;
  conforms "POST" added reply;
  let sent =
    Dynarray.get w.archivist.additions
      (Dynarray.length w.archivist.additions - 1)
  in
  Check.that "the addition is its sender's" (sent.added_by = did);
  List.iter
    (fun (name, value) ->
      Check.that
        (Printf.sprintf "the %s it cites goes with it" name)
        (List.assoc_opt name sent.added_fields = Some value))
    cited;
  let refusal = Protocol.archivist_error "representation-text-not-the-holder" in
  let words =
    Yojson.Safe.Util.to_string
      (Check.at
         (Protocol.archivist_error_body "representation-text-not-the-holder"
            [ ("jobId", "job-2"); ("holder", "another"); ("writer", did) ])
         [ "error" ])
  in
  with_mode
    ~set:(fun () ->
      w.archivist.mode.refuse_additions <- Some (refusal.status, words))
    ~reset:(fun () -> w.archivist.mode.refuse_additions <- None)
    (fun () ->
      let reply = add () in
      status "one for a job its sender does not hold" 412 reply;
      conforms "POST" added reply;
      Check.equal "the error" (`String words) (`String (error_of reply)))

let media_token (w : World.t) token id checksum =
  text_member "token"
    (Call.call ~token
       ~json:
         (`Assoc [ ("resourceId", `String id); ("checksum", `String checksum) ])
       (World.origin w) "POST"
       (Protocol.path Gateway "POST" "/api/tokens/media"))

let media_alias = "/api/resources/{id}"

(* Each way a bearer reads the bytes of the resource [id]: by the pipe, and by
   its alias. The route, and a read by it that carries [headers] and asks for
   [query]. *)
let ways_by_bearer (w : World.t) id =
  let token = World.person w "reader" in
  List.map
    (fun template ->
      ( template,
        fun ~headers query ->
          Call.call ~token ~headers (World.origin w) "GET"
            (asking
               (Protocol.path_of Gateway "GET" template [ ("id", id) ])
               query) ))
    [ "/resources/{id}"; media_alias ]

(* And each way there is, a media token alone among them. Its read names the
   file the token is minted for: the one the query names, or [linked]. *)
let ways_to_read (w : World.t) id ~linked =
  let token = World.person w "reader" in
  let by_media_token ~headers query =
    let query =
      if List.mem_assoc "checksum" query then query
      else ("checksum", linked) :: query
    in
    let media = media_token w token id (List.assoc "checksum" query) in
    Call.call ~headers (World.origin w) "GET"
      (asking
         (Protocol.path_of Gateway "GET" media_alias [ ("id", id) ])
         (("token", media) :: query))
  in
  ways_by_bearer w id @ [ (media_alias, by_media_token) ]

let calls_since (w : World.t) asked =
  List.filteri (fun at _ -> at >= asked) (Dynarray.to_list w.archivist.calls)

(* Each of [ways] to read a resource's bytes, asked for with [headers] and
   [query], is a 404 that says [message]. *)
let not_found_each_way what ?(headers = []) ways query message =
  List.iter
    (fun (template, read) ->
      let what = Printf.sprintf "%s: %s" template what in
      let reply = read ~headers query in
      status what 404 reply;
      conforms "GET" template reply;
      Check.equal what
        (`String (Protocol.message_text message))
        (`String (error_of reply));
      Check.equal (what ^ ": its code")
        (`String (Protocol.message_code message))
        (`String (text_member "code" reply)))
    ways

let small_upload ?(extra = []) () =
  form ~file:("x", "text/plain")
    ([
       ("name", "n");
       ("format", "text/plain");
       ("storageUri", "file://uploads/" ^ Fresh.uuid ());
     ]
    @ extra)

let upload_for_a_job { world = w; _ } =
  let watcher = profile_watcher w in
  let uploader, did = World.agent w ~roles:[] "uploads-for-a-job" in
  let cited =
    [ ("sourceResourceId", "res-source"); ("jobId", "job-2"); ("attempt", "1") ]
  in
  let reply = World.upload w uploader (small_upload ~extra:cited ()) in
  status "an upload for a job" 202 reply;
  conforms "POST" "/resources" reply;
  let recorded = last_upload w in
  Check.that "the upload is its sender's" (recorded.principal = did);
  List.iter
    (fun (name, value) ->
      Check.that
        (Printf.sprintf "the %s it cites goes with it" name)
        (List.assoc_opt name recorded.fields = Some value))
    cited;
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
      (412, "Attempt 1 of job job-2 is not the one that is open");
      (500, "The record could not be written");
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
  Archivist_standin.hold_beside w.archivist id
    (Archivist_standin.file_as ~rel:"source" ("file://beside-" ^ id)
       "text/plain")
    source;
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
          (`String (required_header "content-type" reply));
        says_which what ~named:true (checksum bytes) reply)
      (ways_to_read w id ~linked:(checksum bytes))
  in
  serves "the display, by its checksum" every_byte "image/png";
  serves "the source, by its checksum" source "text/plain";
  let other = checksum "other bytes" in
  not_found_each_way "a checksum no representation has"
    (ways_to_read w id ~linked:other)
    [ ("checksum", other) ]
    "representation-not-found";
  (* No media token is minted for what is not a checksum. *)
  List.iter
    (fun (what, asked) ->
      not_found_each_way what (ways_by_bearer w id)
        [ ("checksum", asked) ]
        "representation-not-found")
    [ ("what is no checksum", "strokes & more"); ("an empty checksum", "") ]

(* The Archivist must have been asked once since [asked], with the `Accept` whose
   lines are [accept], as one line or as they came. What a read with none asks
   for may be said to it as all types. *)
let passed_on what (w : World.t) asked accept =
  match calls_since w asked with
  | [ call ] -> (
      let one lines = `String (String.concat ", " lines) in
      match (accept, Accept.lines_of call.headers) with
      | [], ([] | [ "*/*" ]) -> ()
      | _, came ->
          Check.equal
            (what ^ ": the Archivist's Accept")
            (one accept) (one came))
  | calls ->
      failwith
        (Printf.sprintf "%s: the Archivist was asked %d times" what
           (List.length calls))

let chosen_by_accept { world = w; _ } =
  Accept.each_case ~holding:(Archivist_standin.holding w.archivist)
    (fun id case ->
      List.iter
        (fun (template, read) ->
          let what = Printf.sprintf "%s: %s" template case.why in
          let asked = Dynarray.length w.archivist.calls in
          let reply = read ~headers:(Accept.headers case.accept) [] in
          conforms "GET" template reply;
          Accept.holds what id case reply ~described:(fun () ->
              Hashtbl.find w.archivist.descriptions id);
          kept what
            (match case.answer with
            | Given _ | Described -> asked_again
            | Refused _ -> `Null)
            reply;
          passed_on what w asked case.accept)
        (ways_by_bearer w id))

(* A picture beside a paper, and a read that would have the picture. *)
let paper_and_picture (w : World.t) =
  let id = "res-" ^ Fresh.uuid () in
  let paper = "a paper" and picture = "a picture of it" in
  store ~bytes:paper w id "application/pdf";
  Archivist_standin.hold_beside w.archivist id
    (Archivist_standin.file_as ~rel:"thumbnail" ("file://beside-" ^ id)
       "image/png")
    picture;
  (id, paper, picture, Accept.headers [ "image/png" ])

let description_type = Definitions_schemas.Get_resource_response.media_type

let named_whatever_is_accepted { world = w; _ } =
  let id, paper, _, _ = paper_and_picture w in
  Hashtbl.replace w.archivist.descriptions id
    (Archivist_standin.description id "Named");
  List.iter
    (fun (template, read) ->
      List.iter
        (fun accept ->
          let what = template ^ ", asked for " ^ accept in
          let reply =
            read
              ~headers:(Accept.headers [ accept ])
              [ ("checksum", checksum paper) ]
          in
          status what 200 reply;
          conforms "GET" template reply;
          Check.equal what (`String paper) (`String reply.Call.text);
          says_which what ~named:true (checksum paper) reply)
        [ "image/png"; description_type ])
    (ways_to_read w id ~linked:(checksum paper))

let range_of_the_chosen { world = w; _ } =
  let id, _, picture, headers = paper_and_picture w in
  let asking range = ("range", range) :: headers in
  let holds = Byte_range.holds ~media_type:"image/png" ~bytes:picture in
  List.iter
    (fun (template, read) ->
      let part = read ~headers:(asking "bytes=2-8") [] in
      conforms "GET" template part;
      holds template (Part (2, 8)) part;
      says_which template ~named:false (checksum picture) part;
      let past = read ~headers:(asking "bytes=5000-") [] in
      conforms "GET" template past;
      holds (template ^ ", past its end") Not_satisfiable past)
    (ways_by_bearer w id)

let pipe_for_an_agent { world = w; _ } =
  let id = "res-" ^ Fresh.uuid () in
  store w id "text/markdown";
  let agent, _ = World.agent w ~roles:[] "reading-model" in
  let reply = read_bytes w agent id in
  status "the pipe, for an agent" 200 reply;
  conforms "GET" "/resources/{id}" reply;
  Check.that "the pipe serves the bytes verbatim" (reply.text = every_byte);
  Check.equal "its content type" (`String "text/markdown")
    (`String (required_header "content-type" reply));
  (* The Archivist is asked by the gateway, as itself: the agent shows the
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
  let linked = checksum every_byte in
  not_found_each_way "no such resource"
    (ways_to_read w ("res-" ^ Fresh.uuid ()) ~linked)
    [] "resource-not-found";
  not_found_each_way "an unknown resource, asked for its description"
    ~headers:(Accept.headers [ description_type ])
    (ways_by_bearer w ("res-" ^ Fresh.uuid ()))
    [] "resource-not-found";
  not_found_each_way "a resource with no bytes"
    (ways_to_read w without_bytes ~linked)
    [] "representation-not-found";
  not_found_each_way "a resource with no bytes, asked for a type it has not"
    ~headers:(Accept.headers [ "image/png" ])
    (ways_by_bearer w without_bytes)
    [] "representation-not-found"

let every_read = [ "/resources/{id}"; "/resources/{id}/annotations" ]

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
            (Archivist_standin.description "res-stored" "Stored");
          Hashtbl.replace w.archivist.annotations id (fun () ->
              Some (`Assoc [ ("annotations", `List []); ("total", `Int 0) ])))
        id;
      let asked = Dynarray.length w.archivist.calls in
      List.iter
        (fun (path, accept) ->
          let what =
            String.concat ", for "
              (Printf.sprintf "%s with %s: %s" path segment why :: accept)
          in
          let reply =
            Call.call ~token ~headers:(Accept.headers accept) (World.origin w)
              "GET"
              (Protocol.fill_template
                 (Protocol.path Gateway "GET" path)
                 [ ("id", segment) ])
          in
          status what 404 reply;
          match Call.non_conformance Gateway "GET" path reply with
          | [] -> ()
          | problems -> failwith (what ^ ": " ^ String.concat "; " problems))
        [
          ("/resources/{id}", []);
          ("/resources/{id}", [ description_type ]);
          (media_alias, []);
          (media_alias, [ description_type ]);
          ("/resources/{id}/annotations", []);
        ];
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
    (ways_to_read w id ~linked:(checksum Byte_range.bytes))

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
    (ways_to_read w id ~linked:(checksum bytes))

let refused_whole { world = w; _ } =
  let id = "res-" ^ Fresh.uuid () in
  store w id "video/mp4";
  let headers = [ ("range", "bytes=5000-") ] in
  let other = checksum "other bytes" in
  not_found_each_way "no such resource" ~headers
    (ways_to_read w ("res-" ^ Fresh.uuid ()) ~linked:other)
    [] "resource-not-found";
  not_found_each_way "a checksum it has none of" ~headers
    (ways_to_read w id ~linked:other)
    [ ("checksum", other) ]
    "representation-not-found";
  List.iter
    (fun (template, read) ->
      let what = template ^ ": a type it has none of" in
      let reply =
        read ~headers:(headers @ Accept.headers [ "image/webp" ]) []
      in
      conforms "GET" template reply;
      Accept.refuses what id No_such_type reply)
    (ways_by_bearer w id);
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
  let ways = ways_to_read w id ~linked:(checksum bytes) in
  List.iter
    (fun (template, read) ->
      Byte_range.holds template ~media_type ~bytes
        (Part (512, 1023))
        (read ~headers named))
    ways;
  store w id media_type;
  not_found_each_way "the content it had" ~headers ways named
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

(* Of a resource with no display, so that nothing but the description could be
   the answer. *)
let description_whole { world = w; _ } =
  let id = "res-" ^ Fresh.uuid () in
  let described =
    Archivist_standin.description id "Described"
      ~representations:
        [
          `Assoc
            [ ("mediaType", `String "text/plain"); ("rel", `String "source") ];
        ]
  in
  Hashtbl.replace w.archivist.descriptions id described;
  let headers = Accept.headers [ description_type ] in
  List.iter
    (fun (template, read) ->
      List.iter
        (fun (what, headers) ->
          let reply = read ~headers [] in
          conforms "GET" template reply;
          Accept.describes (template ^ what) described reply;
          kept (template ^ what) asked_again reply)
        [ ("", headers); (", by a range", ("range", "bytes=0-4") :: headers) ])
    (ways_by_bearer w id);
  not_found_each_way "the same resource, asked for anything"
    (ways_by_bearer w id) [] "representation-not-found"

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

let no_bus_request { world = w; requests } =
  let token = World.person w "uploader" in
  ignore (World.upload w token (small_upload ()) : Call.reply);
  ignore
    (World.upload w token (small_upload ~extra:[ ("cloneToken", "t") ] ())
      : Call.reply);
  ignore
    (read_bytes
       ~headers:(Accept.headers [ description_type ])
       w token
       ("res-" ^ Fresh.uuid ())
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
        "an anchored text made for a job goes to the Archivist with the job \
         and the attempt it cites, whose refusal of one is a 412 in its words"
        anchored_text_for_a_job;
      case
        "an upload made for a job goes to the Archivist with the job and the \
         attempt it cites, and a token carrying no name publishes no profile"
        upload_for_a_job;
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
      case "the pipe serves an agent the stored bytes, as it serves a person"
        pipe_for_an_agent;
      case
        "a representation is read by its checksum, from the pipe and its media \
         alias, and a checksum the resource has none of is a 404"
        pipe_by_checksum;
      case
        "a read that names no checksum hands the Archivist its Accept, and is \
         given what the Archivist chooses by it, or its 406 as it came \
         (definitions/tables/archivist/accept_cases.ml)"
        chosen_by_accept;
      case
        "a read that names a checksum is given that one, whatever its Accept, \
         by a media token too"
        named_whatever_is_accepted;
      case "a range is one of the representation the Accept chose"
        range_of_the_chosen;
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
        "the pipe and the annotations answer 503 when the Archivist cannot \
         serve them"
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
      case
        "the JSON-LD description is the record's answer to a read that names \
         its type, never cached, and of a resource with no display too"
        description_whole;
      case
        "a resource's annotations are the record's answer, passed through \
         unread and never cached, and 404 for an unknown resource"
        annotations_passed_through;
      case
        "the gateway makes no bus request of its own: an upload and a \
         description ask the Archivist over HTTP"
        no_bus_request;
    ]
