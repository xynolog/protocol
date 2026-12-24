(* A resource's representations (ARCHIVIST.md § How each event changes the
   views, § The HTTP surface): the display a resource is created with, the
   files added to it, each read by its checksum, and what moving one or
   removing one changes. *)

open Xynolog_conformance
open Support
open Case

let picture = "\x89PNG\r\n\x1a\na sketch, as a picture"
let strokes = "a sketch, as its strokes"
let png = "image/png"
let drawing = "application/vnd.apple.drawing"
let ada w = World.person_did w.A.world "ada"

(* What an upload states of a file it adds: its place, its media type and
   its role. *)
let stated ?(format = drawing) ?(rel = "source") uri =
  [ ("storageUri", uri); ("format", format); ("rel", rel) ]

(* What each upload that is refused for its role would add, and the role. *)
let never_added =
  [ ("a second display", "display"); ("an anchored text", "anchored-text") ]

(* The representation a resource holds of [content], as [fields] states
   it. *)
let held fields content =
  `Assoc
    [
      ("mediaType", str (List.assoc "format" fields));
      ("checksum", str (A.sha256 content));
      ("byteSize", `Int (String.length content));
      ("rel", str (List.assoc "rel" fields));
      ("storageUri", str (List.assoc "storageUri" fields));
    ]

let display uri = held (stated ~format:png ~rel:"display" uri) picture

(* A picture, in a place of [name]'s own, and the place of the drawing it
   was made from. *)
let places name =
  ( Printf.sprintf "file://sketches/%s.png" name,
    Printf.sprintf "file://sketches/%s.drawing" name )

let sketch w name =
  let uri, beside = places name in
  let id = A.created w (ada w) (("format", png) :: fields name uri) picture in
  (id, uri, beside)

let representations w id =
  Check.at (view w id) [ "resource"; "representations" ]

let answered what fields content (reply : Call.reply) =
  Check.equal (what ^ ": its status") (`Int 200) (`Int reply.status);
  Check.equal what
    (`Assoc [ ("representation", held fields content) ])
    (json_of what reply)

(* Another spelling of the place [uri] names. *)
let spelled_otherwise uri = "file:///" ^ String.sub uri 7 (String.length uri - 7)
let staged w uri = A.until_indexed w (A.in_tree w (A.content_path w uri))

let absent w uri =
  Check.that
    ("nothing is stored at " ^ uri)
    (not (Sys.file_exists (A.content_path w uri)));
  Check.that ("nothing is indexed at " ^ uri) (A.storage_uri_entry w uri = None)

let added w =
  let id, uri, beside = sketch w "added" in
  let follower = A.person w "follower" ~scopes:[ id ] in
  let bea = World.person_did w.A.world "bea" in
  let source = stated beside in
  answered "the representation added" source strokes
    (A.add w bea id source strokes);
  Check.equal "the bytes in the working tree" (str strokes)
    (str (A.read_file (A.content_path w beside)));
  Check.equal "the resource's representations"
    (`List [ display uri; held source strokes ])
    (representations w id);
  let event = last "the stream" (A.stored w id) in
  Check.like "the event"
    (`Assoc
       [
         ("type", str "yield:representation-added");
         ("resourceId", str id);
         ("userId", str bea);
         ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
       ])
    event;
  Check.equal "the event's payload"
    (`Assoc [ ("representation", held source strokes) ])
    (Check.at event [ "payload" ]);
  let _, frame =
    scoped_fact follower "the scoped fact" "yield:representation-added" id
  in
  Check.equal "the scoped fact" event (Protocol.unstamped frame.payload);
  (* Every file a resource holds is known as its own. *)
  List.iter
    (fun uri ->
      Check.equal
        ("the storage-uri entry for " ^ uri)
        (uri_entry uri id)
        (present uri (A.storage_uri_entry w uri)))
    [ uri; beside ];
  let listed =
    Check.list
      (A.ask follower "browse:directory-requested"
         (`Assoc [ ("path", str "sketches") ]))
      [ "entries" ]
  in
  List.iter
    (fun uri ->
      let name = Filename.basename uri in
      let entry =
        present name
          (List.find_opt
             (fun entry -> Protocol.at entry [ "name" ] = Some (str name))
             listed)
      in
      Check.like name
        (`Assoc [ ("tracked", `Bool true); ("resourceId", str id) ])
        entry)
    [ uri; beside ];
  staged w beside

let with_a_language w =
  let id, _, beside = sketch w "with-a-language" in
  let fields =
    stated ~format:"text/markdown" beside @ [ ("language", "es-ES") ]
  in
  let reply = A.add w (ada w) id fields "# Boceto\n" in
  Check.equal "the representation's language" (str "es-ES")
    (Check.at
       (json_of "the representation added" reply)
       [ "representation"; "language" ])

let already_held w =
  let id, uri, beside = sketch w "already-held" in
  let source = stated beside in
  answered "the representation added" source strokes
    (A.add w (ada w) id source strokes);
  let elsewhere = "file://sketches/already-held-elsewhere.drawing" in
  (* Its bytes say it is held, and not its key, its role or its place. *)
  answered "the same file added again" source strokes
    (A.add w (ada w) id source strokes);
  answered "the same bytes, stated otherwise" source strokes
    (A.add w (ada w) id (stated ~rel:"other" elsewhere) strokes);
  answered "the display's bytes"
    (stated ~format:png ~rel:"display" uri)
    picture
    (A.add w (ada w) id (stated ~format:png ~rel:"preview" elsewhere) picture);
  absent w elsewhere;
  Check.equal "the resource's events"
    (strs [ "yield:created"; "yield:representation-added" ])
    (types_of (A.stored w id))

(* What an addition stopped between storing its file and recording it leaves
   is taken into the record when it is sent again. *)
let stored_and_not_recorded w =
  let id, uri, beside = sketch w "stored" in
  A.write w beside strokes;
  let source = stated beside in
  answered "the representation added" source strokes
    (A.add w (ada w) id source strokes);
  Check.equal "the resource's representations"
    (`List [ display uri; held source strokes ])
    (representations w id)

let at_once w =
  let id, _, beside = sketch w "at-once" in
  let source = stated beside in
  let one, two =
    Eio.Fiber.pair
      (fun () -> A.add w (ada w) id source strokes)
      (fun () -> A.add w (ada w) id source strokes)
  in
  answered "the first" source strokes one;
  answered "the second" source strokes two;
  Check.equal "the resource's events"
    (strs [ "yield:created"; "yield:representation-added" ])
    (types_of (A.stored w id))

let one_place_at_once w =
  let one, _, beside = sketch w "one-place" in
  let other, _, _ = sketch w "one-place-again" in
  let source = stated beside in
  let first, second =
    Eio.Fiber.pair
      (fun () -> A.add w (ada w) one source strokes)
      (fun () -> A.add w (ada w) other source "other strokes")
  in
  let added, refused, holder, bytes =
    if first.Call.status = 200 then (first, second, one, strokes)
    else (second, first, other, "other strokes")
  in
  answered "the one added" source bytes added;
  holds_http_error "the other" "representation-place-taken"
    [ ("uri", beside) ]
    refused;
  Check.equal "the bytes at the place" (str bytes)
    (str (A.read_file (A.content_path w beside)));
  Check.equal "the storage-uri entry" (uri_entry beside holder)
    (present beside (A.storage_uri_entry w beside))

(* The places a file may not be added at, each with the refusal of it that
   the route of [prefix] answers. *)
let refused_places prefix =
  let of_working_tree name uri =
    ( prefix ^ "-place-invalid",
      uri,
      [ ("refusal", refusal name [ ("uri", uri) ]) ] )
  and hidden uri = (prefix ^ "-place-hidden", uri, [ ("uri", uri) ]) in
  [
    of_working_tree "storage-uri-scheme" "sketches/no-scheme.drawing";
    of_working_tree "storage-uri-outside" "file://../outside.drawing";
    hidden "file://.xynolog/config.yaml";
    hidden "file://.git/config";
    hidden "file://sketches/.hidden/strokes.drawing";
    hidden "file://sketches/.strokes.drawing";
  ]

let refused w =
  let id, uri, beside = sketch w "refused" in
  let other, others, _ = sketch w "anothers" in
  let by = ada w in
  let source = stated beside in
  let naming what field (reply : Call.reply) =
    Check.equal (what ^ ": its status") (`Int 400) (`Int reply.status);
    Check.contains_text what field
      (A.string_member "error" (json_of what reply))
  in
  let post headers parts =
    let kind, body = Call.multipart parts in
    A.http w ~route:"/resources/{id}/representations" ~body
      ~headers:(("content-type", kind) :: headers)
      "POST"
      (A.resource_path id "/representations")
  in
  let parts = A.text_parts source @ [ A.file_part "file" strokes ] in
  holds_http_error "unattributed" "representation-unattributed" []
    (post [ ("Idempotency-Key", Fresh.uuid ()) ] parts);
  naming "unkeyed" "Idempotency-Key" (post [ ("Xynolog-Principal", by) ] parts);
  holds_http_error "not multipart" "representation-not-multipart" []
    (A.http w ~route:"/resources/{id}/representations"
       ~json:(`Assoc (List.map (fun (name, value) -> (name, str value)) source))
       ~headers:
         [ ("Xynolog-Principal", by); ("Idempotency-Key", Fresh.uuid ()) ]
       "POST"
       (A.resource_path id "/representations"));
  naming "without a file" "file"
    (post
       [ ("Xynolog-Principal", by); ("Idempotency-Key", Fresh.uuid ()) ]
       (A.text_parts source));
  List.iter
    (fun missing ->
      naming ("without " ^ missing) missing
        (A.add w by id (List.remove_assoc missing source) strokes))
    [ "format"; "rel"; "storageUri" ];
  (* A resource has the display it was created with, and no other; and no
     upload adds an anchored text. *)
  List.iter
    (fun (what, rel) ->
      naming what "rel" (A.add w by id (stated ~rel beside) strokes))
    never_added;
  let unknown = "application/x-not-a-thing" in
  holds_http_error "an unknown media type" "representation-unsupported-media"
    [ ("type", unknown) ]
    (A.add w by id (stated ~format:unknown beside) strokes);
  List.iter
    (fun (name, uri, fill) ->
      holds_http_error uri name fill (A.add w by id (stated uri) strokes))
    (refused_places "representation");
  (* An addition replaces no file: not one the record holds, by whatever URI
     its place is named, nor one of the working tree's that it does not. *)
  let untracked = "file://sketches/refused-untracked.drawing" in
  A.write w untracked "somebody's own file";
  let unfollowed = "file://sketches/refused-unfollowed.drawing" in
  Unix.symlink "nothing-is-here" (A.content_path w unfollowed);
  List.iter
    (fun (what, uri) ->
      holds_http_error what "representation-place-taken"
        [ ("uri", uri) ]
        (A.add w by id (stated uri) strokes))
    [
      ("the display's own place", uri);
      ("another resource's place", others);
      ("another resource's place, spelled otherwise", spelled_otherwise others);
      ("the place of a file the record does not hold", untracked);
      ("the place of a directory", "file://sketches");
      ("a place inside a file", others ^ "/strokes.drawing");
      ("the place of a link to nothing", unfollowed);
    ];
  List.iter
    (fun (uri, bytes) ->
      Check.equal ("the bytes at " ^ uri) (str bytes)
        (str (A.read_file (A.content_path w uri))))
    [ (others, picture); (untracked, "somebody's own file") ];
  (* Nor is another resource's file taken for one nobody holds, when its
     bytes are the ones added and either spells its place otherwise. *)
  let strokes_at name spelled =
    let _, uri = places name in
    ignore
      (A.created w by (("format", drawing) :: fields name (spelled uri)) strokes
        : string);
    uri
  in
  List.iter
    (fun (what, uri) ->
      holds_http_error what "representation-place-taken"
        [ ("uri", uri) ]
        (A.add w by id (stated uri) strokes))
    [
      ( "the same bytes, another resource's, spelled otherwise",
        spelled_otherwise (strokes_at "the-same-bytes" Fun.id) );
      ( "the same bytes, which the record spells otherwise",
        strokes_at "the-same-bytes-again" spelled_otherwise );
    ];
  List.iter
    (fun (what, id) ->
      holds_http_error what "representation-no-resource" []
        (A.add w by id source strokes))
    [
      ("a resource not held", String.make 32 'd');
      ("an id that is not one", "not an id");
    ];
  absent w beside;
  Check.equal "the display's bytes" (str picture)
    (str (A.read_file (A.content_path w uri)));
  List.iter
    (fun id ->
      Check.equal "the resource's events" (strs [ "yield:created" ])
        (types_of (A.stored w id)))
    [ id; other ]

(* What a read of a resource's bytes answers. *)
let reads w id what ?checksum media bytes =
  let reply = A.content w ?checksum id in
  Check.equal (what ^ ": its status") (`Int 200) (`Int reply.status);
  Check.equal
    (what ^ ": its content type")
    (str media)
    (header reply "content-type");
  Check.that (what ^ ": its bytes") (reply.text = bytes)

let served w =
  let id, _, beside = sketch w "served" in
  ignore (A.add w (ada w) id (stated beside) strokes : Call.reply);
  let answers = reads w id in
  answers "with no checksum" png picture;
  answers "the display's checksum" ~checksum:(A.sha256 picture) png picture;
  answers "the source's checksum" ~checksum:(A.sha256 strokes) drawing strokes;
  List.iter
    (fun (what, checksum) ->
      holds_http_error what "content-no-checksum"
        [ ("id", id); ("checksum", checksum) ]
        (A.content w ~checksum id))
    [
      ("a checksum no representation has", A.sha256 "other bytes");
      ("the checksum in capitals", String.uppercase_ascii (A.sha256 strokes));
      ("what is no checksum", "strokes");
      ("an empty checksum", "");
    ];
  let nowhere = String.make 32 'd' in
  holds_http_error "a resource not held" "content-no-resource"
    [ ("id", nowhere) ]
    (A.content w ~checksum:(A.sha256 strokes) nowhere)

(* The bytes at [uri], as `yield:update` states them of a resource. *)
let new_content id uri bytes =
  `Assoc
    [
      ("resourceId", str id);
      ("storageUri", str uri);
      ("contentChecksum", str (A.sha256 bytes));
      ("byteSize", `Int (String.length bytes));
    ]

(* New content is the display's: another representation keeps its own, and
   its file is no new content of the resource's. *)
let updated w =
  let id, uri, beside = sketch w "updated" in
  let source = stated beside in
  let editor = A.person w "editor" in
  ignore (A.add w (ada w) id source strokes : Call.reply);
  Check.equal "the refusal of another file's place"
    (str (refusal "update-not-the-display" [ ("uri", beside) ]))
    (str (A.refused editor "yield:update" (new_content id beside strokes)));
  let next = picture ^ ", drawn again" in
  A.write w uri next;
  ignore (A.ask editor "yield:update" (new_content id uri next) : Yojson.Safe.t);
  Check.equal "the resource's representations"
    (`List
       [
         held (stated ~format:png ~rel:"display" uri) next; held source strokes;
       ])
    (representations w id)

(* ── Further files, in the upload that makes the resource ───────────── *)

let created_whole w =
  let uri, beside = places "created-whole" in
  let preview = "file://sketches/created-whole-small.png" in
  let small = picture ^ ", small" in
  let source = stated beside
  and smaller = stated ~format:png ~rel:"preview" preview in
  let sent = ("format", png) :: fields "Created whole" uri in
  let further = [ (source, strokes); (smaller, small) ] in
  let key = Fresh.uuid () in
  let id = A.recorded_id (A.upload w ~key ~further (ada w) sent picture) in
  let whole () =
    Check.equal "the resource's representations"
      (`List [ display uri; held source strokes; held smaller small ])
      (representations w id);
    Check.like "the resource's events"
      (`List
         (List.mapi
            (fun index type_ ->
              `Assoc
                [
                  ("type", str type_);
                  ("userId", str (ada w));
                  ("metadata", `Assoc [ ("sequenceNumber", `Int (index + 1)) ]);
                ])
            [
              "yield:created";
              "yield:representation-added";
              "yield:representation-added";
            ]))
      (`List (A.stored w id))
  in
  whole ();
  List.iter
    (fun (uri, bytes) ->
      Check.equal ("the bytes at " ^ uri) (str bytes)
        (str (A.read_file (A.content_path w uri)));
      Check.equal
        ("the storage-uri entry for " ^ uri)
        (uri_entry uri id)
        (present uri (A.storage_uri_entry w uri)))
    [ (uri, picture); (beside, strokes); (preview, small) ];
  List.iter (staged w) [ beside; preview ];
  Check.equal "the upload sent again" (str id)
    (str (A.recorded_id (A.upload w ~key ~further (ada w) sent picture)));
  whole ()

(* A key is held to the display alone, so a repeat may bring a file the first
   attempt did not. *)
let completed w =
  let uri, beside = places "completed" in
  let source = stated beside in
  let sent = ("format", png) :: fields "Completed" uri in
  let key = Fresh.uuid () in
  let id = A.recorded_id (A.upload w ~key (ada w) sent picture) in
  let again =
    A.upload w ~key ~further:[ (source, strokes) ] (ada w) sent picture
  in
  Check.equal "the upload sent again" (str id) (str (A.recorded_id again));
  Check.equal "the resource's representations"
    (`List [ display uri; held source strokes ])
    (representations w id)

(* The same stop, played out: the record loses the line of the last file, and
   the very upload is sent again. *)
let stopped_partway (w : A.t) =
  let uri, beside = places "stopped-partway" in
  let source = stated beside in
  let sent = ("format", png) :: fields "Stopped partway" uri in
  let key = Fresh.uuid () in
  let upload () =
    A.recorded_id
      (A.upload w ~key ~further:[ (source, strokes) ] (ada w) sent picture)
  in
  let id = upload () in
  let file = A.stream_dir w id // A.first_event_file () in
  ignore (Archivist.stop w.archivist : int option);
  (match String.split_on_char '\n' (A.read_file file) with
  | [ created; _; "" ] -> A.write_file file (created ^ "\n")
  | lines ->
      failwith
        (Printf.sprintf "the stream's file holds %d lines" (List.length lines)));
  A.restart w;
  Check.equal "the representations, one's line lost"
    (`List [ display uri ])
    (representations w id);
  Check.equal "the upload sent again" (str id) (str (upload ()));
  Check.equal "the resource's representations"
    (`List [ display uri; held source strokes ])
    (representations w id)

(* A repeat is refused as the upload would be, and before it adds any of its
   files: the resource is left as it was. *)
let completed_too_late w =
  let uri, beside = places "too-late" in
  let sent = ("format", png) :: fields "Too late" uri in
  let key = Fresh.uuid () in
  let id = A.recorded_id (A.upload w ~key (ada w) sent picture) in
  ignore
    (A.created w (ada w)
       (("format", drawing) :: fields "There by then" beside)
       "other strokes"
      : string);
  let preview = "file://sketches/too-late-small.png" in
  let smaller = stated ~format:png ~rel:"preview" preview in
  holds_http_error "the upload sent again" "upload-place-taken"
    [ ("uri", beside) ]
    (A.upload w ~key
       ~further:[ (smaller, picture ^ ", small"); (stated beside, strokes) ]
       (ada w) sent picture);
  absent w preview;
  Check.equal "the resource's representations"
    (`List [ display uri ])
    (representations w id)

(* A resource holds the same bytes once, in the upload that makes it too, and
   a file it will not hold has no place to be refused for. *)
let bytes_sent_twice w =
  let _, taken, _ = sketch w "a-place-of-its-own" in
  let uri, beside = places "sent-twice" in
  let source = stated beside in
  let id =
    A.recorded_id
      (A.upload w
         ~further:
           [
             (stated ~format:png ~rel:"preview" taken, picture);
             (source, strokes);
             (stated ~rel:"other" beside, strokes);
           ]
         (ada w)
         (("format", png) :: fields "Sent twice" uri)
         picture)
  in
  Check.equal "the resource's representations"
    (`List [ display uri; held source strokes ])
    (representations w id)

let refused_whole w =
  let _, taken, _ = sketch w "a-place-taken" in
  let untracked = "file://sketches/refused-whole-untracked.drawing" in
  A.write w untracked "somebody's own file";
  let _, beside = places "refused-whole" in
  (* In a directory nothing else is in, so there is none yet. *)
  let around = "file://refused-whole" in
  let uri = around ^ "/picture.png" in
  let sent = ("format", png) :: fields "Refused whole" uri in
  let streams () = strs (sorted (List.map fst (A.streams w))) in
  let before = streams () in
  let good = (stated beside, strokes) in
  let upload further = A.upload w ~further (ada w) sent picture in
  List.iter
    (fun (name, uri, fill) ->
      holds_http_error uri name fill (upload [ good; (stated uri, strokes) ]))
    (refused_places "upload");
  List.iter
    (fun (what, place, further) ->
      holds_http_error what "upload-place-taken"
        [ ("uri", place) ]
        (upload further))
    [
      ("another resource's place", taken, [ good; (stated taken, "others") ]);
      ("the display's own place", uri, [ (stated uri, strokes) ]);
      ( "the display's own place, spelled otherwise",
        spelled_otherwise uri,
        [ (stated (spelled_otherwise uri), strokes) ] );
      ("one place for two", beside, [ good; (stated beside, "others") ]);
      ( "one place for two, spelled otherwise",
        spelled_otherwise beside,
        [ good; (stated (spelled_otherwise beside), "others") ] );
      ( "a place inside the display's",
        uri ^ "/strokes.drawing",
        [ (stated (uri ^ "/strokes.drawing"), strokes) ] );
      ("a place the display's is inside", around, [ (stated around, strokes) ]);
      ( "the place of a file the record does not hold",
        untracked,
        [ good; (stated untracked, strokes) ] );
    ];
  let unknown = "application/x-not-a-thing" in
  holds_http_error "an unknown media type" "upload-unsupported-media"
    [ ("type", unknown) ]
    (upload [ (stated ~format:unknown beside, strokes) ]);
  let described fields parts =
    A.forwarded w ~route:"/resources" ~roles:[] ~key:(Fresh.uuid ()) (ada w)
      (A.text_parts (sent @ fields)
      @ A.file_part "file" picture
        :: List.map (A.file_part "representation") parts)
      "/resources"
  in
  let one =
    Yojson.Safe.to_string
      (`List [ `Assoc (List.map (fun (k, v) -> (k, str v)) (stated beside)) ])
  in
  List.iter
    (fun (what, fields, parts) ->
      let reply = described fields parts in
      Check.equal (what ^ ": its status") (`Int 400) (`Int reply.status);
      Check.contains_text what "representationFields"
        (A.string_member "error" (json_of what reply)))
    ([
       ("a file nothing describes", [], [ strokes ]);
       ("a description of no file", [ ("representationFields", one) ], []);
       ( "one description for two files",
         [ ("representationFields", one) ],
         [ strokes; "others" ] );
       ("what is no JSON", [ ("representationFields", "not json") ], [ strokes ]);
       ( "what is no list",
         [ ("representationFields", {|{"rel":"source"}|}) ],
         [ strokes ] );
     ]
    @ List.map
        (fun (what, rel) ->
          ( what,
            [
              ( "representationFields",
                Yojson.Safe.to_string
                  (`List
                     [
                       `Assoc
                         (List.map
                            (fun (k, v) -> (k, str v))
                            (stated ~rel beside));
                     ]) );
            ],
            [ strokes ] ))
        never_added);
  Check.equal "the streams" before (streams ());
  absent w uri;
  absent w beside

let cloned w =
  let source, _, beside = sketch w "cloned" in
  ignore (A.add w (ada w) source (stated beside) strokes : Call.reply);
  let owner = A.person w "owner" in
  let token =
    A.string_member "token"
      (A.ask owner "yield:clone-token-requested" (on source))
  in
  let uri, beside = places "the-clone" in
  let traced = stated ~format:"image/svg+xml" beside in
  let clone =
    A.recorded_id
      (A.upload w
         ~further:[ (traced, "<svg/>") ]
         owner.did
         ([ ("format", png); ("cloneToken", token) ] @ fields "The clone" uri)
         picture)
  in
  Check.equal "the clone's events"
    (strs [ "yield:cloned"; "yield:representation-added" ])
    (types_of (A.stored w clone));
  Check.equal "the clone's representations"
    (`List [ display uri; held traced "<svg/>" ])
    (representations w clone)

(* ── What no command records yet, read from the log ─────────────────── *)

(* Write events of [id], each its type and its payload, at the end of its
   stream while the Archivist is stopped, and start it again. *)
let recorded_by_hand (w : A.t) id events =
  let next = List.length (A.stored w id) + 1 in
  let file = A.stream_dir w id // A.first_event_file () in
  ignore (Archivist.stop w.archivist : int option);
  Out_channel.with_open_gen [ Open_append; Open_binary ] 0o644 file (fun out ->
      List.iteri
        (fun index (type_, payload) ->
          output_string out
            (Yojson.Safe.to_string
               (`Assoc
                  [
                    ("type", str type_);
                    ("resourceId", str id);
                    ("userId", str (ada w));
                    ("version", `Int 1);
                    ("payload", `Assoc payload);
                    ("id", str (Fresh.uuid ()));
                    ("timestamp", str "2026-02-02T02:02:02.002Z");
                    ( "metadata",
                      `Assoc [ ("sequenceNumber", `Int (next + index)) ] );
                  ])
            ^ "\n"))
        events);
  A.restart w

(* The display is told by its role, not by where it is in the list, and
   nothing is read in place of one that is not there. *)
let told_by_its_role w =
  let id, uri, beside = sketch w "told-by-its-role" in
  let source = stated beside in
  let editor = A.person w "editor" in
  ignore (A.add w (ada w) id source strokes : Call.reply);
  recorded_by_hand w id
    [
      ("yield:representation-removed", [ ("checksum", str (A.sha256 picture)) ]);
    ];
  Check.equal "the representations, the display removed"
    (`List [ held source strokes ])
    (representations w id);
  holds_http_error "the bytes of a resource with no display"
    "content-no-representation"
    [ ("id", id) ]
    (A.content w id);
  reads w id "the source's checksum" ~checksum:(A.sha256 strokes) drawing
    strokes;
  Check.equal "the refusal of new content for no display"
    (str (refusal "update-not-the-display" [ ("uri", uri) ]))
    (str (A.refused editor "yield:update" (new_content id uri picture)));
  Check.equal "its anchored text"
    (`Assoc [ ("kind", str "unknown") ])
    (A.anchored_text w id);
  Check.equal "the refusal of an annotation on it"
    (str (refusal "resource-not-found" []))
    (str
       (A.refused editor "mark:create-request"
          (`Assoc
             [ ("resourceId", str id); ("request", highlight id "a sketch" 0) ])));
  Check.equal "the refusal of a token to copy it"
    (str (refusal "clone-content-not-found" []))
    (str (A.refused editor "yield:clone-token-requested" (on id)));
  recorded_by_hand w id
    [ ("yield:representation-added", [ ("representation", display uri) ]) ];
  Check.equal "the representations, the display last"
    (`List [ held source strokes; display uri ])
    (representations w id);
  reads w id "with no checksum" png picture;
  let next = picture ^ ", drawn again" in
  A.write w uri next;
  ignore (A.ask editor "yield:update" (new_content id uri next) : Yojson.Safe.t);
  Check.equal "the representations, the display given new content"
    (`List
       [
         held source strokes; held (stated ~format:png ~rel:"display" uri) next;
       ])
    (representations w id);
  reads w id "the new content" png next

let moved w =
  let id, uri, beside = sketch w "moved" in
  ignore (A.add w (ada w) id (stated beside) strokes : Call.reply);
  let filed = "file://sketches/filed/moved.drawing"
  and shown = "file://sketches/filed/moved.png" in
  let move from to_ =
    ("yield:moved", [ ("fromUri", str from); ("toUri", str to_) ])
  in
  recorded_by_hand w id [ move beside filed ];
  Check.equal "the representations, the source moved"
    (`List [ display uri; held (stated filed) strokes ])
    (representations w id);
  recorded_by_hand w id [ move uri shown ];
  Check.equal "the representations, the display moved"
    (`List [ display shown; held (stated filed) strokes ])
    (representations w id);
  List.iter
    (fun uri ->
      Check.that
        ("no storage-uri entry for " ^ uri)
        (A.storage_uri_entry w uri = None))
    [ uri; beside ];
  List.iter
    (fun uri ->
      Check.equal
        ("the storage-uri entry for " ^ uri)
        (uri_entry uri id)
        (present uri (A.storage_uri_entry w uri)))
    [ shown; filed ]

(* Two resources have been at one place, and the one that was there first
   leaves it: the place is still the other's. *)
let left_to_another w =
  let first, uri, _ = sketch w "left" in
  let second =
    A.created w (ada w)
      (("format", png) :: fields "Left to another" uri)
      "another picture"
  in
  Check.equal "the storage-uri entry" (uri_entry uri second)
    (present uri (A.storage_uri_entry w uri));
  let elsewhere = "file://sketches/left/first.png" in
  recorded_by_hand w first
    [ ("yield:moved", [ ("fromUri", str uri); ("toUri", str elsewhere) ]) ];
  Check.equal "the entry for the place it left" (uri_entry uri second)
    (present uri (A.storage_uri_entry w uri));
  Check.equal "the entry for the place it moved to"
    (uri_entry elsewhere first)
    (present elsewhere (A.storage_uri_entry w elsewhere))

let removed w =
  let id, uri, beside = sketch w "removed" in
  let source = stated beside in
  ignore (A.add w (ada w) id source strokes : Call.reply);
  let elsewhere = "file://sketches/removed-elsewhere.drawing" in
  (* An addition of bytes the resource holds changes neither the view nor the
     index. *)
  recorded_by_hand w id
    [
      ( "yield:representation-added",
        [ ("representation", held (stated elsewhere) strokes) ] );
    ];
  Check.equal "the representations, the same bytes added again"
    (`List [ display uri; held source strokes ])
    (representations w id);
  Check.that "no storage-uri entry for the second place"
    (A.storage_uri_entry w elsewhere = None);
  recorded_by_hand w id
    [
      ("yield:representation-removed", [ ("checksum", str (A.sha256 strokes)) ]);
    ];
  Check.equal "the representations, the source removed"
    (`List [ display uri ])
    (representations w id);
  Check.that "no storage-uri entry for the file removed"
    (A.storage_uri_entry w beside = None);
  Check.equal "the display's storage-uri entry" (uri_entry uri id)
    (present uri (A.storage_uri_entry w uri))

let tests implementations =
  with_archivist implementations "a representation"
    [
      case
        "is added to a resource beside its display: stored, recorded, indexed \
         and published"
        added;
      case "keeps the language its upload states" with_a_language;
      case
        "whose bytes the resource holds is answered with the one that holds \
         them, and nothing is stored or recorded"
        already_held;
      case
        "whose bytes are at its place already, and not in the record, is \
         recorded"
        stored_and_not_recorded;
      case "added twice at once is recorded once" at_once;
      case
        "added at one place for two resources at once is added to one, and \
         refused to the other"
        one_place_at_once;
      case "that cannot be added is refused, and nothing is stored or recorded"
        refused;
      case
        "is read by its checksum, and the display with none; a checksum the \
         resource has no representation of is 404"
        served;
      case
        "keeps its bytes when the display is given new content, and is no new \
         content of the resource's"
        updated;
      case
        "is the display by its role, wherever it is among them, and with none \
         the resource has no content"
        told_by_its_role;
      case "moves by the place it was in, whichever it is" moved;
      case "that moves leaves its place to a resource that is there by then"
        left_to_another;
      case "is removed by its checksum, and its storage-uri entry with it"
        removed;
    ]
  @ with_archivist implementations "an upload with further files"
      [
        case
          "makes a resource that holds them all, each recorded after it, and \
           sent again adds nothing"
          created_whole;
        case "sent again with a file its resource lacks adds it" completed;
        case "sent again adds a file a stop kept from being recorded"
          stopped_partway;
        case
          "sent again is refused, and adds nothing, when a file's place has \
           been taken since"
          completed_too_late;
        case "holds once the bytes it brings twice" bytes_sent_twice;
        case "is refused whole for a file that cannot be added" refused_whole;
        case
          "makes a clone that holds the files it brings, and not its source's"
          cloned;
      ]
