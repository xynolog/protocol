(* Resources (ARCHIVIST.md § Resources, § The record on disk, § Facts, § The
   HTTP surface): an upload stored and recorded, what the record then holds
   and publishes, and the commands that change a resource. *)

open Xynolog_conformance
open Support
open Case

let uuid =
  "^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$"

let timestamp = "^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}\\.\\d{3}Z$"
let minted = "^[0-9a-f]{32}$"

(* The fact [sequence] of the stream of [id], on that resource's scope, as
   far as the id the gateway gives it goes. *)
let scoped_at channel id sequence : Bus_stream.frame =
  {
    channel;
    correlation_id = None;
    scope = Some id;
    payload =
      `Assoc [ ("metadata", `Assoc [ ("sequenceNumber", `Int sequence) ]) ];
  }

let uploaded w =
  let ada = World.person_did w.A.world "ada" in
  let watcher = A.sidecar w "watcher" in
  let content = "# Overview\n\nThe record of everything.\n" in
  let uri = "file://docs/overview.md" in
  let typed = strs (entity_types 1) in
  let id =
    A.created w ada
      [
        ("name", "Overview");
        ("storageUri", uri);
        ("language", "en");
        ("entityTypes", Yojson.Safe.to_string typed);
      ]
      content
  in
  (* The id is the Archivist's to mint. *)
  Check.that ("the id's form: " ^ id) (Check.matches_re minted id);
  (* The bytes are in the working tree, where the storage URI says. *)
  Check.equal "the bytes in the working tree" (str content)
    (str (A.read_file (A.content_path w uri)));
  (* One line, in the stream filed by the shard of the id. *)
  Check.equal "the stream's files"
    (strs [ A.first_event_file () ])
    (strs (A.stream_files w (Resource id)));
  let line =
    match A.stream_lines w (Resource id) with
    | [ line ] -> line
    | lines ->
        failwith
          (Printf.sprintf "the stream holds %d lines" (List.length lines))
  in
  let event = Yojson.Safe.from_string line in
  Check.equal "the event's keys, in order"
    (strs
       [
         "type";
         "resourceId";
         "userId";
         "version";
         "payload";
         "id";
         "timestamp";
         "metadata";
       ])
    (match event with
    | `Assoc members -> strs (List.map fst members)
    | other -> failwith (Check.shown other ^ " is not an object"));
  Check.equal "the line, as compact JSON"
    (str (Yojson.Safe.to_string event))
    (str line);
  Check.like "the event"
    (`Assoc
       [
         ("type", str "yield:created");
         ("resourceId", str id);
         ("userId", str ada);
         ("version", `Int 1);
         ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
       ])
    event;
  let event_id = A.string_member "id" event in
  Check.that ("the event's id: " ^ event_id) (Check.matches_re uuid event_id);
  let at = A.string_member "timestamp" event in
  Check.that ("the event's timestamp: " ^ at) (Check.matches_re timestamp at);
  let payload = Check.at event [ "payload" ] in
  Check.like "the event's payload"
    (`Assoc
       [
         ("name", str "Overview");
         ("format", str "text/markdown");
         ("contentChecksum", str (A.sha256 content));
         ("contentByteSize", `Int (String.length content));
         ("storageUri", str uri);
         ("entityTypes", typed);
         ("language", str "en");
         ("isDraft", `Bool false);
       ])
    payload;
  let by_ada = attributed (person ada) (person ada) in
  Check.matching "who is behind it" by_ada payload;
  Check.that "the payload carries no origin"
    (Protocol.at payload [ "originatedFrom" ] = None);
  Check.that "the event carries no correlationId"
    (Protocol.at event [ "correlationId" ] = None);
  (* The view, filed by the same shard, is what the event adds up to. *)
  let view = view w id in
  Check.equal "the view's last sequence" (`Int 1)
    (Check.at view [ "lastSequence" ]);
  Check.equal "the view's annotations"
    (`Assoc
       [
         ("resourceId", str id);
         ("annotations", `List []);
         ("version", `Int 1);
         ("updatedAt", str at);
       ])
    (Check.at view [ "annotations" ]);
  Check.like "the view's resource"
    (`Assoc
       [
         ("@id", str id);
         ("name", str "Overview");
         ("archived", `Bool false);
         ("entityTypes", typed);
         ("dateCreated", str at);
         ("isDraft", `Bool false);
         ( "representations",
           `List
             [
               `Assoc
                 [
                   ("mediaType", str "text/markdown");
                   ("checksum", str (A.sha256 content));
                   ("byteSize", `Int (String.length content));
                   ("rel", str "display");
                   ("language", str "en");
                   ("storageUri", str uri);
                 ];
             ] );
       ])
    (Check.at view [ "resource" ]);
  Check.matching "who the view's resource shows it is by"
    (List.remove_assoc "creator" by_ada)
    (Check.at view [ "resource" ]);
  (* The index answers which resource is at the URI. *)
  Check.equal "the storage-uri entry" (uri_entry uri id)
    (Option.get (A.storage_uri_entry w uri));
  Check.equal "the storage-uri entry's keys, in order"
    (strs [ "uri"; "resourceId" ])
    (match Yojson.Safe.from_string (A.read_file (A.storage_uri_path w uri)) with
    | `Assoc members -> strs (List.map fst members)
    | other -> failwith (Check.shown other ^ " is not an object"));
  (* The fact is the stored event, published once with no scope. *)
  let of_it e = Protocol.at e [ "resourceId" ] = Some (str id) in
  Check.equal "the fact" event (A.fact watcher ~matches:of_it "yield:created");
  Check.equal "the facts of its creation" (`Int 1)
    (`Int
       (List.length
          (List.filter of_it (A.facts ~type_:"yield:created" watcher))))

(* Who is behind a resource is whoever sent it, whatever they send: a form
   that names somebody else, and a command that does. *)
let not_as_it_says (w : A.t) =
  let ada = A.person w "ada" in
  let other = person (World.person_did w.world "someone-else") in
  let said = attributed other other in
  let content = "sent by one, and said to be another's\n" in
  let uploaded =
    A.created w ada.did
      (List.map (fun (name, who) -> (name, Yojson.Safe.to_string who)) said
      @ fields "Said in a form" "file://docs/said-in-a-form.md")
      content
  in
  let uri = "file://docs/said-in-a-command.md" in
  A.write w uri content;
  let created =
    A.string_member "resourceId"
      (A.ask ada "yield:create"
         (`Assoc
            ([
               ("name", str "Said in a command");
               ("storageUri", str uri);
               ("contentChecksum", str (A.sha256 content));
               ("byteSize", `Int (String.length content));
               ("format", str "text/markdown");
             ]
            @ said)))
  in
  List.iter
    (fun id ->
      Check.matching "who is behind it"
        (attributed (person ada.did) (person ada.did))
        (Check.at (List.hd (A.stored w (Resource id))) [ "payload" ]))
    [ uploaded; created ]

(* A resource whose uploader stated the address it came from. Each way of
   learning it is recorded as stated, of an address of any scheme, and new
   content leaves it. *)
let originated w =
  let ada = A.person w "ada" in
  let of_view id = Protocol.at (view w id) [ "resource"; "originatedFrom" ] in
  let recorded index (address, learned) =
    let stated = origin address learned in
    let id =
      A.created w ada.did
        [
          ("name", "Kept " ^ learned);
          ("storageUri", Printf.sprintf "file://kept/%d.md" index);
          ("originatedFrom", Yojson.Safe.to_string stated);
        ]
        (learned ^ "\n")
    in
    Check.equal
      ("the event's origin, " ^ learned)
      stated
      (Check.at
         (List.hd (A.stored w (Resource id)))
         [ "payload"; "originatedFrom" ]);
    Check.equal
      ("the descriptor's origin, " ^ learned)
      stated
      (Option.get (of_view id));
    (id, stated)
  in
  let kept =
    List.mapi recorded
      [
        ("https://example.org/article?id=7#second", "given");
        ("message:%3Ckept@example.org%3E", "read");
        ("https://example.org/stated", "stated");
      ]
  in
  let id, stated = List.hd kept in
  let uri = "file://kept/0.md" in
  let next = "new content\n" in
  renewed w ada id uri next;
  Check.equal "the descriptor's origin after new content" stated
    (Option.get (of_view id))

let scoped w =
  let ada = World.person_did w.A.world "ada" in
  let id =
    A.created w ada
      [ ("name", "Scoped"); ("storageUri", "file://docs/scoped.md") ]
      "scoped\n"
  in
  let follower = A.person w "follower" ~scopes:[ id ] in
  Check.equal "the answer" (`Assoc []) (A.ask follower "mark:archive" (on id));
  let message, frame =
    scoped_fact follower "the scoped fact" "mark:archived" id
  in
  Check.equal "the scoped fact's id"
    (str (persisted_id (scoped_at "mark:archived" id 2)))
    (match message.id with Some i -> str i | None -> `Null);
  Check.like "the scoped fact"
    (`Assoc
       [
         ("type", str "mark:archived");
         ("resourceId", str id);
         ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
       ])
    frame.payload;
  Check.that "the scoped fact carries no correlationId"
    (frame.correlation_id = None);
  Check.equal "the unscoped fact"
    (Protocol.unstamped frame.payload)
    (A.fact follower
       ~matches:(fun e -> Protocol.at e [ "resourceId" ] = Some (str id))
       "mark:archived")

(* A film of [bytes], and the check of each read of it that [cases] make. *)
let filmed w name bytes =
  let media_type = "video/mp4" in
  let id =
    A.created w
      (World.person_did w.A.world "ada")
      (("format", media_type) :: fields name ("file://films/" ^ name ^ ".mp4"))
      bytes
  in
  fun (why, headers, answer) ->
    Byte_range.holds why ~media_type ~bytes answer (A.content w ~headers id)

let ranged w = List.iter (filmed w "ranged" Byte_range.bytes) Byte_range.cases

let ranged_at_once w =
  Eio.Fiber.List.iter
    (filmed w "ranged-at-once" (Lazy.force Byte_range.large))
    Byte_range.large_cases

(* A read of the whole of a file this large takes many times readSeconds, so
   a range of its end is answered in time only by a read that begins there.
   On the disk it takes the room of what is written of it, and no more. No
   command is sent meanwhile: one that stores or stages the file would read
   it whole. Nor is an answer held past a mebibyte, since a service that
   ignores the range sends the file. *)
let far_into_a_file (w : A.t) =
  let media_type = "video/mp4" in
  let uri = "file://films/far-into-a-file.mp4" in
  let id =
    A.created w
      (World.person_did w.world "ada")
      (("format", media_type) :: fields "Far into a file" uri)
      "a film\n"
  in
  let length = 1 lsl 40 in
  let past_32_bits = "past 32 bits" and at_the_end = "the end" in
  let parts =
    [
      ((1 lsl 32) + 5, past_32_bits);
      (length - String.length at_the_end, at_the_end);
    ]
  in
  let file = Unix.openfile (A.content_path w uri) [ O_WRONLY ] 0 in
  Fun.protect
    ~finally:(fun () -> Unix.close file)
    (fun () ->
      Unix.ftruncate file length;
      List.iter
        (fun (first, part) ->
          ignore (Unix.lseek file first SEEK_SET : int);
          Check.equal "what was written of the file"
            (`Int (String.length part))
            (`Int (Unix.write_substring file part 0 (String.length part))))
        parts);
  let within = float_of_int (Protocol.document_limit Archivist "readSeconds") in
  let holds range ~first part =
    match
      Eio.Time.Timeout.run (Run.within within) (fun () ->
          Ok (A.content w ~at_most:(1 lsl 20) ~headers:[ ("range", range) ] id))
    with
    | Ok reply -> Byte_range.is_part range ~media_type ~length ~first part reply
    | Error `Timeout ->
        failwith (Printf.sprintf "%s: not answered within %g s" range within)
  in
  List.iter
    (fun (first, part) ->
      holds
        (Printf.sprintf "bytes=%d-%d" first (first + String.length part - 1))
        ~first part)
    parts;
  holds
    (Printf.sprintf "bytes=-%d" (String.length at_the_end))
    ~first:(length - String.length at_the_end)
    at_the_end

let edited w =
  let uri = "file://docs/edited.md" and media_type = "text/markdown" in
  let id =
    A.created w
      (World.person_did w.A.world "ada")
      (("format", media_type) :: fields "Edited" uri)
      "ten bytes\n"
  in
  List.iter
    (fun (bytes, reads) ->
      A.write w uri bytes;
      List.iter
        (fun (headers, answer) ->
          Byte_range.holds
            (Printf.sprintf "%S, %s" bytes
               (String.concat ""
                  (List.map (fun (name, value) -> name ^ ": " ^ value) headers)))
            ~media_type ~bytes answer (A.content w ~headers id))
        reads)
    [
      ( "fourteen bytes",
        [
          ([], Byte_range.Whole);
          ([ ("range", "bytes=10-") ], Part (10, 13));
          ([ ("range", "bytes=14-") ], Not_satisfiable);
        ] );
      ( "five\n",
        [
          ([], Whole);
          ([ ("range", "bytes=-3") ], Part (2, 4));
          ([ ("range", "bytes=5-9") ], Not_satisfiable);
        ] );
      ( "",
        [
          ([], Whole);
          ([ ("range", "bytes=0-") ], Whole);
          ([ ("range", "bytes=-5") ], Whole);
        ] );
    ]

let refused_whole w =
  let uri = "file://docs/refused-whole.md" in
  let id =
    A.created w
      (World.person_did w.A.world "ada")
      (fields "Refused whole" uri)
      "short\n"
  in
  let headers = [ ("range", "bytes=5000-") ] in
  let nowhere = String.make 32 'e' and other = A.sha256 "other bytes" in
  holds_http_error "a resource it does not hold" "content-no-resource"
    [ ("id", nowhere) ]
    (A.content w ~headers nowhere);
  holds_http_error "a checksum no representation has" "content-no-checksum"
    [ ("id", id); ("checksum", other) ]
    (A.content w ~headers ~checksum:other id);
  Accept.refuses "a type it has none of" id No_such_type
    (A.content w ~headers:(headers @ Accept.headers [ "image/webp" ]) id);
  let anonymous =
    A.http w ~anonymous:true ~headers ~route:"/resources/{id}/content" "GET"
      (A.resource_path id "/content")
  in
  Check.equal "no token" (`Int (messages ()).unauthorized.status)
    (`Int anonymous.status);
  Sys.remove (A.content_path w uri);
  holds_http_error "a file that is not there" "content-read-failed" []
    (A.content w ~headers id)

let not_held w =
  List.iter
    (fun id ->
      List.iter
        (fun (what, accept) ->
          holds_http_error
            (Printf.sprintf "%s of %s" what id)
            "content-no-resource"
            [ ("id", id) ]
            (A.content w ~headers:(Accept.headers accept) id))
        [
          ("the content", []);
          ( "the description",
            [ Definitions_schemas.Get_resource_response.media_type ] );
        ])
    unused_ids

(* It has the annotations of the resource, and none on another that links to
   it. *)
let described w =
  let reader = A.person w "reader" in
  let created name =
    A.created w reader.did
      (fields name (Printf.sprintf "file://docs/%s.md" name))
      "described\n"
  in
  let id = created "Described" and other = created "Linking" in
  let grace = A.person w "grace" in
  ignore (marked grace id (highlight id "described" 0) : string);
  let link = marked grace other (linking (highlight other "described" 0)) in
  ignore
    (update_body grace other link [ op "add" [ ("item", link_to id) ] ]
      : Yojson.Safe.t);
  let reply =
    A.content w id
      ~headers:
        (Accept.headers
           [ Definitions_schemas.Get_resource_response.media_type ])
  in
  let browsed = A.ask reader "browse:resource-requested" (on id) in
  Check.like "the descriptor browse answers"
    (`Assoc
       [
         ("resource", `Assoc [ ("@id", str id); ("name", str "Described") ]);
         ("lastSequence", `Int 2);
       ])
    browsed;
  let annotations =
    match A.annotations w id with
    | Some listed -> Check.at listed [ "annotations" ]
    | None -> failwith "it has no annotations"
  in
  Check.equal "how many annotations it has" (`Int 1)
    (`Int (List.length (Yojson.Safe.Util.to_list annotations)));
  Accept.describes "the JSON-LD"
    (`Assoc
       [
         ("resource", Check.at browsed [ "resource" ]);
         ("annotations", annotations);
       ])
    reply

let guarded w =
  let id =
    A.created w
      (World.person_did w.A.world "ada")
      [ ("name", "Guarded"); ("storageUri", "file://docs/guarded.md") ]
      "guarded\n"
  in
  let person = World.person w.world "ada" in
  let unauthorized = (messages ()).unauthorized in
  let refused what (reply : Call.reply) challenge =
    Check.equal (what ^ ": its status") (`Int unauthorized.status)
      (`Int reply.status);
    Check.equal what
      (`Assoc [ ("error", str unauthorized.error) ])
      (json_of what reply);
    Check.equal (what ^ ": its challenge") (str challenge)
      (header reply "www-authenticate")
  in
  List.iter
    (fun (meth, path, route) ->
      refused
        (Printf.sprintf "%s %s with no token" meth path)
        (A.http w ~anonymous:true ~route meth path)
        unauthorized.absent;
      List.iter
        (fun (who, token) ->
          refused
            (Printf.sprintf "%s %s as %s" meth path who)
            (A.http w ~token ~route meth path)
            unauthorized.presented)
        [
          ("a person", person);
          ("a token that is not one", "not-a-token");
          ("a service account without the role", A.service_token ~roles:[] w);
        ])
    [
      ("GET", "/events", "/events");
      ( "GET",
        "/events/resources/" ^ id ^ "?fromSequence=1",
        "/events/resources/{resourceId}" );
      ("GET", "/events/vocabulary?fromSequence=1", "/events/vocabulary");
      ( "GET",
        "/events/principals/"
        ^ Protocol.uri_component (World.person_did w.world "ada")
        ^ "?fromSequence=1",
        "/events/principals/{principalDid}" );
      ("GET", A.resource_path id "/content", "/resources/{id}/content");
      ("GET", A.resource_path id "/annotations", "/resources/{id}/annotations");
      ("POST", "/resources", "/resources");
      ( "POST",
        A.resource_path id "/representations",
        "/resources/{id}/representations" );
    ]

let unrecordable w =
  let ada = World.person_did w.A.world "ada" in
  let form ?(file = true) fields =
    Call.multipart
      (List.map (fun (name, value) -> Call.Field (name, value)) fields
      @
      if file then
        [
          Call.File
            {
              name = "file";
              filename = "upload";
              media = "application/octet-stream";
              bytes = "bytes";
            };
        ]
      else [])
  in
  let uri = "file://docs/refused.md" in
  let good =
    [ ("name", "Refused"); ("storageUri", uri); ("format", "text/markdown") ]
  in
  let keyed () =
    [ ("Xynolog-Principal", ada); ("Idempotency-Key", Fresh.uuid ()) ]
  in
  let post ?(headers = keyed ()) (kind, body) =
    A.http w ~route:"/resources" ~body
      ~headers:(("content-type", kind) :: headers)
      "POST" "/resources"
  in
  let naming what field (reply : Call.reply) =
    Check.equal (what ^ ": its status") (`Int 400) (`Int reply.status);
    Check.contains_text what field
      (A.string_member "error" (json_of what reply))
  in
  holds_http_error "unattributed" "upload-unattributed" []
    (post ~headers:[ ("Idempotency-Key", Fresh.uuid ()) ] (form good));
  naming "unkeyed" "Idempotency-Key"
    (post ~headers:[ ("Xynolog-Principal", ada) ] (form good));
  holds_http_error "not multipart" "upload-not-multipart" []
    (A.http w ~route:"/resources"
       ~json:(`Assoc (List.map (fun (name, value) -> (name, str value)) good))
       ~headers:(keyed ()) "POST" "/resources");
  List.iter
    (fun missing ->
      naming ("without " ^ missing) missing
        (post (form (List.remove_assoc missing good))))
    [ "name"; "format"; "storageUri" ];
  List.iter
    (fun (why, name, limit) ->
      let reply =
        post (form (("name", name) :: List.remove_assoc "name" good))
      in
      naming why "name" reply;
      Resource_names.says_the_limit why limit reply.text)
    Resource_names.refused;
  naming "without a file" "file" (post (form ~file:false good));
  naming "a file with no filename" "file"
    (post (form ~file:false (good @ [ ("file", "bytes") ])));
  let unknown = "application/x-not-a-thing" in
  holds_http_error "an unknown media type" "upload-unsupported-media"
    [ ("type", unknown) ]
    (post (form (("format", unknown) :: List.remove_assoc "format" good)));
  List.iter
    (fun format ->
      naming
        (Printf.sprintf "format=%S" format)
        "format"
        (post (form (("format", format) :: List.remove_assoc "format" good))))
    carried_by_no_header;
  List.iter
    (fun (field, value) ->
      naming
        (field ^ "=" ^ value)
        field
        (post (form (good @ [ (field, value) ]))))
    [
      ("entityTypes", List.hd (entity_types 1));
      ("entityTypes", {|{"a":1}|});
      ("sourceResourceId", "not an id");
      ("sourceAnnotationId", "not an id");
      ("jobId", "not an id");
      ("originatedFrom", "https://example.org/page");
      ("originatedFrom", {|{"address":"https://example.org/page"}|});
      ("originatedFrom", {|{"learned":"given"}|});
      ( "originatedFrom",
        {|{"address":"https://example.org/page","learned":"guessed"}|} );
      ("originatedFrom", {|{"address":"example.org/page","learned":"given"}|});
      ( "originatedFrom",
        {|{"address":"https://example.org/page","learned":"given","title":"A page"}|}
      );
    ];
  (* Nothing was stored or recorded for any of them. *)
  Check.that "nothing is stored at the URI"
    (not (Sys.file_exists (A.content_path w uri)));
  Check.that "nothing is indexed at the URI" (A.storage_uri_entry w uri = None)

(* The longest name there is, as it was given: on the event, and in the view. *)
let named_at_length w =
  let ada = World.person_did w.A.world "ada" in
  let id =
    A.created w ada
      (fields Resource_names.longest "file://docs/long.md")
      "Named at length.\n"
  in
  let name = str Resource_names.longest in
  Check.equal "the name on the event" name
    (Check.at (List.hd (A.stored w (Resource id))) [ "payload"; "name" ]);
  Check.equal "the name in the view" name
    (Check.at (view w id) [ "resource"; "name" ])

let misplaced w =
  let owner = A.person w "owner" in
  let upload uri fields =
    A.upload w owner.did
      ([ ("name", "Placed"); ("storageUri", uri) ] @ fields)
      "placed\n"
  in
  (* A part that is `.` alone hides nothing, nor does a `.` further on. *)
  let source = A.recorded_id (upload "file://docs/./v1.0/placed..md" []) in
  Check.equal "the bytes in the working tree" (str "placed\n")
    (str (A.read_file (A.content_path w "file://docs/v1.0/placed..md")));
  let token =
    A.string_member "token"
      (A.ask owner "yield:clone-token-requested" (on source))
  in
  holds_unnameable w (fun uri refusal ->
      List.iter
        (fun (what, fields) ->
          holds_http_error
            (what ^ " at " ^ uri)
            "upload-place-invalid"
            [ ("refusal", refusal) ]
            (upload uri fields))
        [ ("a resource", []); ("a copy", [ ("cloneToken", token) ]) ])

let commanded_elsewhere w =
  let owner = A.person w "owner" in
  let content = "a hidden page\n" in
  A.write w "file://docs/.hidden/page.md" content;
  let id =
    A.created w owner.did
      [ ("name", "Commanded"); ("storageUri", "file://docs/commanded.md") ]
      "commanded\n"
  in
  let token =
    Check.at (A.ask owner "yield:clone-token-requested" (on id)) [ "token" ]
  in
  let bytes =
    [
      ("contentChecksum", str (A.sha256 content));
      ("byteSize", `Int (String.length content));
    ]
  in
  let made =
    [ ("name", str "Elsewhere"); ("format", str "text/markdown") ] @ bytes
  in
  let naming uri operation =
    `Assoc
      (("storageUri", str uri)
      ::
      (match operation with
      | "yield:create" -> made
      | "yield:clone-persist" -> ("parentResourceId", str id) :: made
      (* One token at every place: no refusal spends it. *)
      | "yield:clone-create" -> ("token", token) :: made
      | "yield:update" -> ("resourceId", str id) :: bytes
      | _ -> failwith (operation ^ " has no payload here")))
  in
  holds_unnameable w (fun uri refusal ->
      List.iter
        (fun operation ->
          Check.equal
            (operation ^ " naming " ^ uri)
            (str refusal)
            (str (A.refused owner operation (naming uri operation))))
        (refusal_item "storage-uri-hidden").operations)

(* What a file is said to be is what a read of it answers as its
   `Content-Type`. *)
let said_to_be_what_no_header_carries w =
  let owner = A.person w "owner" in
  let id =
    A.created w owner.did
      (fields "Unsendable" "file://docs/unsendable.md")
      "unsendable\n"
  in
  let token =
    Check.at (A.ask owner "yield:clone-token-requested" (on id)) [ "token" ]
  in
  let uri = "file://docs/unsendable-too.md" and content = "a page\n" in
  A.write w uri content;
  let before = A.recorded_resources w in
  List.iter
    (fun format ->
      List.iter
        (fun (operation, named) ->
          Check.contains_text
            (Printf.sprintf "%s of %S" operation format)
            "format"
            (A.refused owner operation
               (`Assoc
                  (named
                  @ [
                      ("name", str "Unsendable");
                      ("storageUri", str uri);
                      ("format", str format);
                      ("contentChecksum", str (A.sha256 content));
                      ("byteSize", `Int (String.length content));
                    ]))))
        [
          ("yield:create", []);
          ("yield:clone-persist", [ ("parentResourceId", str id) ]);
          (* One token for every media type: no refusal spends it. *)
          ("yield:clone-create", [ ("token", token) ]);
        ])
    carried_by_no_header;
  Check.equal "the resources recorded" (strs before)
    (strs (A.recorded_resources w))

let media_type w =
  let format = "text/plain; charset=utf-8" in
  let id =
    A.created w
      (World.person_did w.A.world "ada")
      [
        ("name", "Charset");
        ("storageUri", "file://docs/charset.txt");
        ("format", format);
      ]
      "plain\n"
  in
  Check.equal "the format recorded" (str format)
    (Check.at (List.hd (A.stored w (Resource id))) [ "payload"; "format" ])

let updated w =
  let editor = A.person w "editor" in
  let uri = "file://docs/updated.md" in
  let id =
    A.created w editor.did
      [ ("name", "Updated"); ("storageUri", uri) ]
      "first\n"
  in
  let next = "second, and longer\n" in
  A.write w uri next;
  Check.equal "the answer"
    (`Assoc [ ("resourceId", str id) ])
    (A.ask editor "yield:update" (new_content id uri next));
  let update =
    match A.stored w (Resource id) with
    | [ _; update ] -> update
    | events ->
        failwith
          (Printf.sprintf "the stream holds %d events" (List.length events))
  in
  Check.like "the update"
    (`Assoc
       [
         ("type", str "yield:updated");
         ("userId", str editor.did);
         ( "payload",
           `Assoc
             [
               ("contentChecksum", str (A.sha256 next));
               ("contentByteSize", `Int (String.length next));
             ] );
         ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
       ])
    update;
  let view = view w id in
  Check.like "the representations"
    (`List
       [
         `Assoc
           [
             ("checksum", str (A.sha256 next));
             ("byteSize", `Int (String.length next));
             ("storageUri", str uri);
           ];
       ])
    (Check.at view [ "resource"; "representations" ]);
  Check.equal "the view's dateModified"
    (Check.at update [ "timestamp" ])
    (Check.at view [ "resource"; "dateModified" ]);
  Check.equal "the view's last sequence" (`Int 2)
    (Check.at view [ "lastSequence" ])

let mismatched w =
  let editor = A.person w "editor" in
  let uri = "file://docs/mismatch.md" in
  let id =
    A.created w editor.did
      [ ("name", "Mismatch"); ("storageUri", uri) ]
      "as stored\n"
  in
  let on_disk = "changed on disk\n" in
  A.write w uri on_disk;
  let first8 text = String.sub (A.sha256 text) 0 8 in
  Check.equal "the refusal"
    (str
       (refusal "checksum-mismatch"
          [
            ("uri", uri);
            ("expected", first8 "something else");
            ("actual", first8 on_disk);
          ]))
    (str
       (A.refused editor "yield:update"
          (`Assoc
             [
               ("resourceId", str id);
               ("storageUri", str uri);
               ("contentChecksum", str (A.sha256 "something else"));
               ("byteSize", `Int 1);
             ])));
  Check.equal "the stream's events" (`Int 1)
    (`Int (List.length (A.stored w (Resource id))))

(* The file is there, with the checksum the command states, so that only the
   resource is wanting. *)
let nobodys w =
  let editor = A.person w "editor" in
  let id = "fedcba9876543210fedcba9876543210" in
  let uri = "file://docs/nobodys.md" in
  let content = "nobody's\n" in
  A.write w uri content;
  Check.equal "the refusal"
    (str (refusal "update-not-the-display" [ ("uri", uri) ]))
    (str (A.refused editor "yield:update" (new_content id uri content)));
  Check.that "no stream is begun"
    (not (Sys.file_exists (A.stream_dir w (Resource id))));
  Check.that "no view is kept" (A.view w id = None)

let already_there w =
  let author = A.person w "author" in
  let uri = "file://notes/already-here.md" in
  let content = "written by hand\n" in
  A.write w uri content;
  let id =
    A.string_member "resourceId"
      (A.ask author "yield:create"
         (`Assoc
            [
              ("name", str "Already here");
              ("storageUri", str uri);
              ("contentChecksum", str (A.sha256 content));
              ("byteSize", `Int (String.length content));
              ("format", str "text/markdown");
              ("originatedFrom", origin "https://example.org/here" "read");
            ]))
  in
  Check.that ("the id's form: " ^ id) (Check.matches_re minted id);
  let created = List.hd (A.stored w (Resource id)) in
  Check.like "the creation"
    (`Assoc
       [
         ("type", str "yield:created");
         ("userId", str author.did);
         ( "payload",
           `Assoc
             [
               ("name", str "Already here");
               ("storageUri", str uri);
               ("entityTypes", `List []);
               ("isDraft", `Bool false);
               ("originatedFrom", origin "https://example.org/here" "read");
             ] );
       ])
    created;
  Check.that "the creation names no language"
    (Protocol.at created [ "payload"; "language" ] = None);
  Check.equal "the storage-uri entry" (uri_entry uri id)
    (Option.get (A.storage_uri_entry w uri))

let archived w =
  let owner = A.person w "owner" in
  let uri = "file://docs/archived.md" in
  let id = A.created w owner.did (fields "Archived" uri) "to be archived\n" in
  let is_archived () = Check.at (view w id) [ "resource"; "archived" ] in
  Check.equal "the archive's answer" (`Assoc [])
    (A.ask owner "mark:archive" (on id));
  Check.equal "archived" (`Bool true) (is_archived ());
  Check.like "the archive"
    (`Assoc [ ("type", str "mark:archived"); ("payload", `Assoc []) ])
    (List.nth (A.stored w (Resource id)) 1);
  (* An archived resource is still found by its URI. *)
  Check.equal "the storage-uri entry" (uri_entry uri id)
    (Option.get (A.storage_uri_entry w uri));
  Check.equal "the unarchive's answer" (`Assoc [])
    (A.ask owner "mark:unarchive" (on id));
  Check.equal "archived" (`Bool false) (is_archived ());
  Check.equal "the stream's events"
    (strs [ "yield:created"; "mark:archived"; "mark:unarchived" ])
    (types_of (A.stored w (Resource id)))

(* Neither command's schema names a member for a file, and neither refuses
   one: what a command carries beside its resource reaches the Archivist as
   it was sent. *)
let archived_naming_a_file w =
  let owner = A.person w "owner" in
  let made name =
    let uri = Printf.sprintf "file://docs/%s.md" name in
    (A.created w owner.did (fields name uri) (name ^ "\n"), uri)
  in
  let id, own = made "archived-naming-a-file" in
  let other, beside = made "beside" in
  let log =
    A.in_tree w (A.stream_dir w (Resource other) // A.first_event_file ())
  in
  let places =
    [
      "file://" ^ log;
      own;
      beside;
      "file://" ^ (A.layout ()).files.project_file.path;
      "file://docs/nothing.md";
      "file://../outside.md";
    ]
  in
  (* The bytes at a place, or null where no file is. *)
  let held uri =
    let path = A.content_path w uri in
    if Sys.file_exists path then str (A.read_file path) else `Null
  in
  List.iter
    (fun uri ->
      let before = held uri in
      List.iter
        (fun channel ->
          let what = Printf.sprintf "%s naming %s" channel uri in
          Check.equal (what ^ ": its answer") (`Assoc [])
            (A.ask owner channel
               (`Assoc [ ("resourceId", str id); ("storageUri", str uri) ]));
          Check.equal (what ^ ": what is there") before (held uri))
        [ "mark:archive"; "mark:unarchive" ])
    places;
  Check.equal "the stream's events"
    (strs
       ("yield:created"
       :: List.concat_map
            (fun _ -> [ "mark:archived"; "mark:unarchived" ])
            places))
    (types_of (A.stored w (Resource id)))

let retyped w =
  let curator = A.person w "curator" in
  let vocabulary = entity_types 4 in
  let kind = List.nth vocabulary in
  let id =
    A.created w curator.did
      [
        ("name", "Typed");
        ("storageUri", "file://docs/typed.md");
        ("entityTypes", Yojson.Safe.to_string (strs [ kind 0; kind 1 ]));
      ]
      "typed\n"
  in
  Check.equal "the answer" (`Assoc [])
    (A.ask curator "mark:update-entity-types"
       (`Assoc
          [
            ("resourceId", str id);
            ("currentEntityTypes", strs [ kind 0; kind 1 ]);
            ("updatedEntityTypes", strs [ kind 1; kind 2; kind 3 ]);
          ]));
  Check.equal "the events after the creation"
    (`List
       [
         `List [ str "mark:entity-tag-added"; str (kind 2) ];
         `List [ str "mark:entity-tag-added"; str (kind 3) ];
         `List [ str "mark:entity-tag-removed"; str (kind 0) ];
       ])
    (`List
       (List.map
          (fun e ->
            `List
              [ Check.at e [ "type" ]; Check.at e [ "payload"; "entityType" ] ])
          (List.tl (A.stored w (Resource id)))));
  Check.equal "the view's entity types"
    (strs [ kind 1; kind 2; kind 3 ])
    (Check.at (view w id) [ "resource"; "entityTypes" ]);
  let unheard = [ "Unheard"; "Of" ] in
  let seeded =
    (Protocol.tables ()).archivist_default_entity_types.entity_types
  in
  Check.that "the vocabulary has neither Unheard nor Of"
    (not (List.exists (fun t -> List.mem t seeded) unheard));
  Check.equal "the refusal"
    (str
       (refusal "entity-type-not-registered"
          [ ("types", String.concat ", " unheard) ]))
    (str
       (A.refused curator "mark:update-entity-types"
          (`Assoc
             [
               ("resourceId", str id);
               ("currentEntityTypes", strs [ kind 1 ]);
               ("updatedEntityTypes", strs (kind 1 :: unheard));
             ])));
  Check.equal "the stream's events" (`Int 4)
    (`Int (List.length (A.stored w (Resource id))))

let filed w =
  let uri = "file://docs/résumé 📚.md" in
  let id =
    A.created w
      (World.person_did w.A.world "ada")
      [ ("name", "Filed"); ("storageUri", uri) ]
      "filed\n"
  in
  Check.that "the stream is where the layout files it"
    (A.stream_files w (Resource id) <> []);
  Check.that "the view is where the layout files it"
    (Sys.file_exists (A.view_path w id));
  Run.eventually "the index entry" 5.0 (fun () -> A.storage_uri_entry w uri)
  |> Check.equal "the storage-uri entry" (uri_entry uri id)

let ordered w =
  let owner = A.person w "owner" in
  let id =
    A.created w owner.did
      [ ("name", "Ordered"); ("storageUri", "file://docs/ordered.md") ]
      "ordered\n"
  in
  let follower = A.person w "follower" ~scopes:[ id ] in
  (* Twenty events of one stream, each sent as the last is answered. *)
  for _ = 1 to 10 do
    List.iter
      (fun operation -> ignore (A.ask owner operation (on id) : Yojson.Safe.t))
      [ "mark:archive"; "mark:unarchive" ]
  done;
  let last = persisted_id (scoped_at "mark:unarchived" id 21) in
  ignore
    (Bus_stream.next follower.stream "the last scoped fact" (fun m ->
         match m.frame with
         | Some f -> f.scope = Some id && m.id = Some last
         | None -> false)
      : Bus_stream.message);
  let of_it e = Protocol.at e [ "resourceId" ] = Some (str id) in
  ignore
    (Run.eventually "the last unscoped fact" 10.0 (fun () ->
         List.find_opt
           (fun e -> of_it e && sequence_of e = 21)
           (A.facts follower))
      : Yojson.Safe.t);
  (* The upload is answered with the creation's fact queued, not published,
     so it may reach the follower, who subscribed after the answer, first. What
     tells the follower where the scope begins is no fact. *)
  let without_creation = function
    | 1 :: rest -> rest
    | sequences -> sequences
  in
  let expected = ints (List.init 20 (fun i -> i + 2)) in
  Check.equal "the scoped facts' sequence numbers" expected
    (ints
       (without_creation
          (List.filter_map
             (fun (f : Bus_stream.frame) ->
               if f.scope = Some id && f.channel <> "bus:resume-gap" then
                 Some (sequence_of f.payload)
               else None)
             (Bus_stream.frames follower.stream))));
  Check.equal "the unscoped facts' sequence numbers" expected
    (ints
       (without_creation
          (List.map sequence_of (List.filter of_it (A.facts follower)))));
  Check.equal "the stream's sequence numbers"
    (ints (1 :: List.init 20 (fun i -> i + 2)))
    (ints (List.map sequence_of (A.stored w (Resource id))))

(* The Steward's stream names the events it follows and no resource
   (STEWARD.md § When it looks), and it hears of each. *)
let to_a_service_that_names_them w =
  let followed = (Protocol.tables ()).steward_followed.events in
  let service = A.sidecar w "follower" in
  let owner = A.person w "owner" in
  let uri = "file://docs/followed.md" and copied = "file://docs/copied.md" in
  let id =
    A.created w owner.did
      [ ("name", "Followed"); ("storageUri", uri) ]
      "followed\n"
  in
  renewed w owner id uri "new bytes\n";
  let source =
    [
      ("storageUri", "file://docs/followed.txt");
      ("format", "text/plain");
      ("rel", "source");
    ]
  in
  Check.equal "the answer to what is added" (`Int 200)
    (`Int (A.add w owner.did id source "beside it\n").status);
  List.iter
    (fun operation -> ignore (A.ask owner operation (on id) : Yojson.Safe.t))
    [ "mark:archive"; "mark:unarchive" ];
  A.write w copied "a copy\n";
  let copy =
    A.string_member "resourceId"
      (A.ask owner "yield:clone-persist"
         (`Assoc
            [
              ("parentResourceId", str id);
              ("name", str "Copied");
              ("storageUri", str copied);
              ("contentChecksum", str (A.sha256 "a copy\n"));
              ("byteSize", `Int 7);
              ("format", str "text/markdown");
            ]))
  in
  let stored = A.stored w (Resource id) @ A.stored w (Resource copy) in
  let ids events = List.map (fun e -> Check.at e [ "id" ]) events in
  let heard () =
    List.filter
      (fun fact -> List.mem (Check.at fact [ "id" ]) (ids stored))
      (A.facts service)
  in
  ignore
    (Run.eventually "every event of the two" 10.0 (fun () ->
         if List.length (heard ()) >= List.length stored then Some () else None)
      : unit);
  Check.equal "what a service heard, each once"
    (`List (List.sort compare (ids stored)))
    (`List (List.sort compare (ids (heard ()))));
  (* No command takes a representation from a resource. *)
  Check.equal "the events the Steward follows that were not among them"
    (strs [ "yield:representation-removed" ])
    (strs
       (List.filter
          (fun type_ -> not (List.exists (of_type type_) stored))
          followed))

let tests implementations =
  with_archivist implementations "a resource"
    [
      case "is stored, recorded and published by an upload" uploaded;
      case "is attributed to whoever sent it, whoever they say it is by"
        not_as_it_says;
      case
        "records the address it came from and how that was learned, as its \
         uploader stated them, and keeps them through new content"
        originated;
      case
        "publishes each event to its resource's scope too, with the id a \
         stream resumes from"
        scoped;
      case
        "serves the content it stored, as the media type recorded, and a range \
         of it: the whole for what is no one range, and a 416 for one it holds \
         no byte of"
        ranged;
      case
        "serves ranges of a large file, asked for at once, each of them whole"
        ranged_at_once;
      case
        "serves a file as it now is in the working tree, its length and its \
         ranges, whatever was recorded"
        edited;
      case
        "refuses a range of what it cannot serve whole, though it would hold \
         no byte of the range"
        refused_whole;
      case
        "answers 404 for content and for a description of a resource it does \
         not hold"
        not_held;
      case
        "describes a resource as JSON-LD, its descriptor as browse answers it \
         and its own annotations alone, and browse with the sequence number of \
         its last event"
        described;
      case "admits only a service to its HTTP surface" guarded;
      case "refuses an upload it cannot record, saying why" unrecordable;
      case "records a name of the most code points one may have as it is given"
        named_at_length;
      case
        "refuses an upload, a copy's too, at a place no caller may name, and \
         leaves what is there"
        misplaced;
      case
        "refuses such a place to every `yield` command that names a file, and \
         leaves what is there"
        commanded_elsewhere;
      case "records the media type as given, parameters included" media_type;
      case
        "refuses a media type that no Content-Type carries to every `yield` \
         command that states one, and records nothing"
        said_to_be_what_no_header_carries;
      case "records new content for a resource: its checksum and size, and when"
        updated;
      case
        "refuses content that is not the checksum the command states, and \
         records nothing"
        mismatched;
      case
        "refuses new content for a resource it does not hold, and begins no \
         stream"
        nobodys;
      case "records content already in the working tree, on yield:create"
        already_there;
      case "archives and unarchives, and is found by its URI while archived"
        archived;
      case
        "leaves every file as it is when an archive or an unarchive names one, \
         a file of the event log too, and records both"
        archived_naming_a_file;
      case "changes a resource's entity types, to types the vocabulary has"
        retyped;
      case "files every stream, view and index entry where the shard table says"
        filed;
    ]
  @ with_archivist implementations ~git_sync:false "a file of 1 TiB"
      [
        case
          "is read from where a range of it begins, past 32 bits and at its \
           end, and no further than the range"
          far_into_a_file;
      ]
  @ with_archivist implementations "the facts"
      [
        case
          "are published in the order their events were appended, to each \
           scope and to none"
          ordered;
        case
          "reach a service that names them and no resource, each once: every \
           one the Steward follows that a command records"
          to_a_service_that_names_them;
      ]
