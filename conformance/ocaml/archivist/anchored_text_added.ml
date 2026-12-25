(* A resource's anchored text, as a representation it is given
   (ARCHIVIST.md § The working tree, § The HTTP surface): one at most, at the
   place the Archivist chooses, and written over by a newer one. *)

open Xynolog_conformance
open Support
open Case

let ada w = World.person_did w.A.world "ada"
let bea w = World.person_did w.A.world "bea"
let anchored = "application/vnd.xynolog.anchored-text+json"

(* The bytes of an anchored text that says [words], one word of a page. *)
let saying words =
  Yojson.Safe.to_string
    (`Assoc
       [
         ("text", str words);
         ( "lines",
           `List
             [
               `Assoc
                 [
                   ("p", `Int 1);
                   ("y", `Int 700);
                   ("h", `Int 12);
                   ("words", `List [ ints [ 72; 30; 0; String.length words ] ]);
                 ];
             ] );
         ("method", str "transcribed");
       ])

let place name = Printf.sprintf "file://papers/%s.pdf" name

(* A resource whose display is [content], of the media type [format]: its id. *)
let shown ?(format = "application/pdf") w name content =
  A.created w (ada w) (("format", format) :: fields name (place name)) content

(* What an upload states of an anchored text read from [content]. *)
let read_from ?replaces ?language ?instrument content =
  let given name = Option.fold ~none:[] ~some:(fun v -> [ (name, v) ]) in
  [
    ("format", anchored);
    ("rel", "anchored-text");
    ("contentChecksum", A.sha256 content);
  ]
  @ given "replaces" (Option.map A.sha256 replaces)
  @ given "language" language
  @ given "instrument" (Option.map Yojson.Safe.to_string instrument)

(* The URI of the schema an anchored text's bytes are. *)
let shape () =
  match Protocol.json_of "components/schemas/PageAnchoredText.json" with
  | Some schema -> Check.at schema [ "$id" ]
  | None -> failwith "the protocol has no PageAnchoredText"

(* The representation of the resource [id] that is [text], read from [content]:
   as the event that adds it says it, and with [instrument] as the resource
   shows it. *)
let held ?language ?instrument w id content text =
  let given name = Option.fold ~none:[] ~some:(fun v -> [ (name, v) ]) in
  `Assoc
    ([
       ("mediaType", str anchored);
       ("checksum", str (A.sha256 text));
       ("byteSize", `Int (String.length text));
       ("rel", str "anchored-text");
       ("contentChecksum", str (A.sha256 content));
       ("storageUri", str (A.anchored_text_place w id));
       ("conformsTo", shape ());
     ]
    @ given "language" (Option.map str language)
    @ given "instrument" instrument)

let answered what expected (reply : Call.reply) =
  Check.equal (what ^ ": its status") (`Int 200) (`Int reply.status);
  Check.equal what expected
    (as_added (Check.at (json_of what reply) [ "representation" ]))

let at_its_place w id =
  A.read_file (A.content_path w (A.anchored_text_place w id))

(* The anchored texts the resource [id] shows. *)
let texts w id =
  `List
    (List.filter
       (fun held -> Protocol.at held [ "rel" ] = Some (str "anchored-text"))
       (Check.list (`Assoc [ ("held", representations w id) ]) [ "held" ]))

(* The payloads that added one to it, first to last. *)
let recorded w id =
  `List
    (List.filter_map
       (fun event ->
         if of_type "yield:representation-added" event then
           Some (Check.at event [ "payload"; "representation" ])
         else None)
       (A.stored w (Resource id)))

(* An upload must be refused in the words of [name], and leave the record and
   the resource's anchored text as they are. *)
let refused w id name fill what send =
  let file () =
    let path = A.content_path w (A.anchored_text_place w id) in
    if Sys.file_exists path then str (A.read_file path) else `Null
  in
  let before = file () in
  holds_http_error what name fill (Conversations.unrecorded w what send);
  Check.equal (what ^ ": the file") before (file ())

let added w =
  let content = "%PDF-1.7 a letter" and text = saying "Hello" in
  let id = shown w "added" content in
  let engine = made_with "A reader" in
  let stated = read_from ~language:"en" ~instrument:engine content in
  let whole = held ~language:"en" ~instrument:engine w id content text in
  answered "the anchored text added" whole (A.add w (bea w) id stated text);
  Check.equal "the resource's anchored text" (`List [ whole ]) (texts w id);
  Check.equal "its file" (str text) (str (at_its_place w id));
  let event = last "the stream" (A.stored w (Resource id)) in
  Check.like "the event"
    (`Assoc
       [
         ("type", str "yield:representation-added");
         ("userId", str (bea w));
         ("instrument", engine);
         ( "payload",
           `Assoc [ ("representation", held ~language:"en" w id content text) ]
         );
       ])
    event;
  let uri = A.anchored_text_place w id in
  Check.equal "its storage-uri entry" (uri_entry uri id)
    (present uri (A.storage_uri_entry w uri));
  let read = A.content w ~checksum:(A.sha256 text) id in
  Check.equal "read by its checksum" (str text) (str read.text);
  Check.equal "read with no checksum" (str content) (str (A.content w id).text);
  A.until_indexed w (A.in_tree w (A.content_path w uri))

(* Every file that unpacks is taken, a decline among them, and none that does
   not. *)
let unpacked w =
  let content = "%PDF-1.7 a table of cases" in
  let id = shown w "unpacked" content in
  List.iter
    (fun (c : Xynolog_protocol.Tables.Text_unpack_cases.cases_item) ->
      match c with
      | Unpacked { why; packed; unpacked = _ } ->
          let replaces =
            match Check.list (`Assoc [ ("held", texts w id) ]) [ "held" ] with
            | [] -> []
            | one :: _ -> [ ("replaces", A.string_member "checksum" one) ]
          in
          answered why (held w id content packed)
            (A.add w (ada w) id (replaces @ read_from content) packed)
      | Refused { why; packed } ->
          let before = Conversations.record w in
          let reply = A.add w (ada w) id (read_from content) packed in
          Check.equal (why ^ ": its status")
            (`Int (http_status "representation-not-an-anchored-text"))
            (`Int reply.status);
          Check.contains_text why "The file is not an anchored text: "
            (A.string_member "error" (json_of why reply));
          Check.equal (why ^ ": the record") before (Conversations.record w))
    (Protocol.tables ()).text_unpack_cases.cases

let written_over w =
  let content = "%PDF-1.7 read twice" in
  let id = shown w "written-over" content in
  let first = saying "Helo" and second = saying "Hello" in
  answered "the first" (held w id content first)
    (A.add w (ada w) id (read_from content) first);
  answered "the second" (held w id content second)
    (A.add w (bea w) id (read_from ~replaces:first content) second);
  let as_left what =
    Check.equal
      (what ^ ": the one it has")
      (`List [ held w id content second ])
      (texts w id);
    Check.equal (what ^ ": its file") (str second) (str (at_its_place w id));
    holds_http_error
      (what ^ ": the first, by its checksum")
      "content-no-checksum"
      [ ("id", id); ("checksum", A.sha256 first) ]
      (A.content w ~checksum:(A.sha256 first) id)
  in
  as_left "written over";
  Check.equal "both are in the log"
    (`List [ held w id content first; held w id content second ])
    (recorded w id);
  from_the_log w;
  as_left "built again from the log"

let sent_again w =
  let content = "%PDF-1.7 sent again" in
  let id = shown w "sent-again" content in
  let first = saying "One" and second = saying "Two" in
  let engine = made_with "A reader" in
  ignore (A.add w (ada w) id (read_from content) first : Call.reply);
  let again =
    let stated = read_from ~replaces:first ~instrument:engine content in
    fun () -> A.add w (bea w) id stated second
  in
  let whole = held ~instrument:engine w id content second in
  answered "the second" whole (again ());
  answered "the second sent again" whole
    (Conversations.unrecorded w "sent again" again);
  (* Changed by hand, or left by a crash: the upload puts it right. *)
  A.write w (A.anchored_text_place w id) "changed by hand";
  answered "the second sent again, its file changed" whole
    (Conversations.unrecorded w "its file changed" again);
  Check.equal "its file put right" (str second) (str (at_its_place w id))

(* The same bytes are recorded where anything else of them is new. *)
let the_same_bytes w =
  let content = "%PDF-1.7 the same bytes" in
  let id = shown w "the-same-bytes" content in
  let text = saying "Same" in
  let engine = made_with "A reader" and newer = made_with "A newer reader" in
  let add ?language ?instrument by content =
    answered "the same bytes"
      (held ?language ?instrument w id content text)
      (A.add w by id
         (read_from ~replaces:text ?language ?instrument content)
         text)
  in
  answered "the first"
    (held ~instrument:engine w id content text)
    (A.add w (ada w) id (read_from ~instrument:engine content) text);
  add ~instrument:engine (bea w) content;
  add ~instrument:newer (bea w) content;
  add (bea w) content;
  add ~language:"en" (bea w) content;
  let next = content ^ ", drawn again" in
  renewed w (A.person w "editor") id (place "the-same-bytes") next;
  Check.equal "new content leaves the text of the old"
    (`List [ held ~language:"en" w id content text ])
    (texts w id);
  add ~language:"en" (bea w) next;
  Check.equal "how many the log has" (`Int 6)
    (`Int (List.length (Check.list (`Assoc [ ("in", recorded w id) ]) [ "in" ])))

let another_is_there w =
  let content = "%PDF-1.7 two readers" in
  let id = shown w "another-is-there" content in
  let first = saying "First" and other = saying "Other" in
  let refused_for what has stated =
    refused w id "representation-text-replaced"
      [ ("checksum", has) ]
      what
      (fun () -> A.add w (bea w) id stated other)
  in
  refused_for "one named where there is none" "none"
    (read_from ~replaces:first content);
  ignore (A.add w (ada w) id (read_from content) first : Call.reply);
  refused_for "none named where there is one" (A.sha256 first)
    (read_from content);
  refused_for "another named" (A.sha256 first)
    (read_from ~replaces:other content);
  (* Two at once that would each be the first: one is, and the other hears so. *)
  let id = shown w "two-at-once" content in
  let one, two =
    Eio.Fiber.pair
      (fun () -> A.add w (ada w) id (read_from content) first)
      (fun () -> A.add w (bea w) id (read_from content) other)
  in
  let kept, late, lost =
    if one.status = 200 then (first, two, "the second")
    else (other, one, "the first")
  in
  holds_http_error lost "representation-text-replaced"
    [ ("checksum", A.sha256 kept) ]
    late;
  Check.equal "the one kept" (`List [ held w id content kept ]) (texts w id);
  Check.equal "its file" (str kept) (str (at_its_place w id))

let not_taken w =
  let content = "%PDF-1.7 not taken" and text = saying "No" in
  let id = shown w "not-taken" content in
  refused w id "representation-text-of-other-content" [] "read from other bytes"
    (fun () -> A.add w (ada w) id (read_from "%PDF-1.7 others") text);
  refused w id "representation-anchored-text-type"
    [ ("type", anchored) ]
    "its media type, for a file that is none"
    (fun () ->
      A.add w (ada w) id
        [
          ("format", anchored);
          ("rel", "other");
          ("storageUri", "file://papers/not-taken.json");
        ]
        text);
  List.iter
    (fun (what, named, stated) ->
      let before = Conversations.record w in
      let reply = A.add w (ada w) id stated text in
      Check.equal (what ^ ": its status") (`Int 400) (`Int reply.status);
      Check.contains_text what named
        (A.string_member "error" (json_of what reply));
      Check.equal (what ^ ": the record") before (Conversations.record w))
    [
      ( "one that names a place",
        "storageUri",
        ("storageUri", "file://papers/chosen.json") :: read_from content );
      ( "one that says not what it was read from",
        "contentChecksum",
        List.remove_assoc "contentChecksum" (read_from content) );
      ( "one of another media type",
        "format",
        ("format", "application/json")
        :: List.remove_assoc "format" (read_from content) );
    ];
  let as_another = [ ("type", anchored) ] in
  let made what fields further =
    holds_http_error what "upload-anchored-text-type" as_another
      (Conversations.unrecorded w what (fun () ->
           A.upload w ~further (ada w) fields content))
  in
  let place = place "not-made" in
  made "a resource whose display is one"
    (("format", anchored) :: fields "Not made" place)
    [];
  made "a resource with one beside its display"
    (("format", "application/pdf") :: fields "Not made" place)
    [
      ( [
          ("format", anchored);
          ("rel", "other");
          ("storageUri", "file://papers/not-made.json");
        ],
        text );
    ];
  holds_http_error "a message that is one" "message-anchored-text-type"
    as_another
    (Conversations.unrecorded w "a message that is one" (fun () ->
         A.say w ~principal:(ada w) (Fresh.uuid ()) "turn"
           [ ("name", "A message"); ("format", anchored) ]
           text));
  (* A display whose bytes are its text has none, and neither has one that
     nothing reads. *)
  List.iter
    (fun (name, format, content) ->
      let id = shown ~format w name content in
      refused w id "representation-text-not-derived"
        [ ("type", format) ]
        ("one for " ^ format)
        (fun () -> A.add w (ada w) id (read_from content) text))
    [
      ("notes", "text/markdown", "# Notes\n");
      ("picture", "image/png", "\x89PNG\r\n\x1a\na picture");
    ]

let tests implementations =
  with_archivist implementations "a resource's anchored text"
    [
      case
        "is a representation at the place the Archivist chooses, that says \
         what it was read from, who added it and with what"
        added;
      case "is taken when its bytes unpack, and refused when they do not"
        unpacked;
      case
        "takes the place of the one it names, in the file and in the resource, \
         and both are in the log"
        written_over;
      case "sent again records nothing, and puts its file right" sent_again;
      case "of the same bytes is recorded again when anything else of it is new"
        the_same_bytes;
      case
        "is refused, and changes nothing, when the resource has another than \
         the one it names"
        another_is_there;
      case
        "is refused for other content, for a display with none, and at a place \
         its sender names"
        not_taken;
    ]
