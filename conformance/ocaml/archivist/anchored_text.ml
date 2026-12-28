(* A resource's anchored text, as a representation it is given
   (ARCHIVIST.md § The working tree, § The HTTP surface): one at most of each
   content its display has had, at the place the Archivist chooses, and written
   over by a newer one of that content; and the resource shows its present
   content's. *)

open Xynolog_conformance
open Support
open Case

let ada w = World.person_did w.A.world "ada"
let bea w = World.person_did w.A.world "bea"
let anchored = Page_anchored_text.media_type
let saying words = Page_anchored_text.saying words
let place name = Printf.sprintf "file://papers/%s.pdf" name

(* A resource whose display is [content], of the media type [format]: its id. *)
let shown ?(format = "application/pdf") w name content =
  A.created w (ada w) (("format", format) :: fields name (place name)) content

(* What an upload states of an anchored text read from [content]. *)
let read_from ?replaces ?language ?instrument content =
  Page_anchored_text.stated
    ?replaces:(Option.map A.sha256 replaces)
    ?language ?instrument (A.sha256 content)

(* The place of the text of [content] that the resource [id] has. *)
let text_place w id content =
  A.anchored_text_place w id ~read_from:(A.sha256 content)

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
       ("storageUri", str (text_place w id content));
       ("conformsTo", Page_anchored_text.shape ());
     ]
    @ given "language" (Option.map str language)
    @ given "instrument" instrument)

let answered what expected (reply : Call.reply) =
  Check.equal (what ^ ": its status") (`Int 200) (`Int reply.status);
  Check.equal what expected
    (as_added (Check.at (json_of what reply) [ "representation" ]))

let at_its_place w id content =
  A.read_file (A.content_path w (text_place w id content))

(* The files kept of the resource [id]: its events, and every text it was
   given. *)
let files w id =
  `Assoc
    (List.map
       (fun (name, bytes) -> (name, str bytes))
       (A.files_under (A.stream_dir w (Resource id))))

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
   the files kept of the resource as they are. *)
let refused w id name fill what send =
  let before = files w id in
  holds_http_error what name fill (Conversations.unrecorded w what send);
  Check.equal (what ^ ": the files") before (files w id)

(* What the resource [id] shows of its texts must be [shown], and a read by
   the checksum of each of [hidden] must find nothing. *)
let shows w id what shown hidden =
  Check.equal (what ^ ": the one it shows") (`List shown) (texts w id);
  List.iter
    (fun text ->
      holds_http_error
        (what ^ ": another, by its checksum")
        "content-no-checksum"
        [ ("id", id); ("checksum", A.sha256 text) ]
        (A.content w ~checksum:(A.sha256 text) id))
    hidden

let added w =
  let content = "%PDF-1.7 a letter" and text = saying "Hello" in
  let id = shown w "added" content in
  let engine = made_with "A reader" in
  let stated = read_from ~language:"en" ~instrument:engine content in
  let whole = held ~language:"en" ~instrument:engine w id content text in
  answered "the anchored text added" whole (A.add w (bea w) id stated text);
  Check.equal "the resource's anchored text" (`List [ whole ]) (texts w id);
  Check.equal "its file" (str text) (str (at_its_place w id content));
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
  let uri = text_place w id content in
  Check.equal "its storage-uri entry" (uri_entry uri id)
    (present uri (A.storage_uri_entry w uri));
  let read = A.content w ~checksum:(A.sha256 text) id in
  Check.equal "read by its checksum" (str text) (str read.text);
  Check.equal "read with no checksum" (str content) (str (A.content w id).text);
  A.until_indexed w (A.in_tree w (A.content_path w uri))

(* Its file is beside its resource's events and is none of them: the stream is
   listed, read and gone on from as if it were not there. *)
let beside_its_events w =
  let content = "%PDF-1.7 beside its events" in
  let id = shown w "beside" content in
  let text = saying "Beside" in
  answered "the anchored text added" (held w id content text)
    (A.add w (ada w) id (read_from content) text);
  let stands what types =
    let stored = A.stored w (Resource id) in
    Check.equal (what ^ ": its events") (strs types) (types_of stored);
    let read = A.read_stream w (Resource id) "?fromSequence=1" in
    Check.equal
      (what ^ ": read by position")
      (`List stored)
      (Check.at (json_of what read) [ "events" ]);
    Check.equal
      (what ^ ": where it is listed to stand")
      (`Int (List.length types))
      (`Int (List.assoc (A.Resource id) (A.streams w)));
    Check.equal
      (what ^ ": the text's file")
      (str text)
      (str (at_its_place w id content))
  in
  let first = [ "yield:created"; "yield:representation-added" ] in
  stands "with a text" first;
  from_the_log w;
  stands "started again" first;
  ignore (A.ask (A.person w "editor") "mark:archive" (on id) : Yojson.Safe.t);
  stands "gone on from" (first @ [ "mark:archived" ])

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
    shows w id what [ held w id content second ] [ first ];
    Check.equal (what ^ ": its file") (str second)
      (str (at_its_place w id content))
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
  A.write w (text_place w id content) "changed by hand";
  answered "the second sent again, its file changed" whole
    (Conversations.unrecorded w "its file changed" again);
  Check.equal "its file put right" (str second)
    (str (at_its_place w id content))

(* The same bytes are recorded where anything else of them is new. *)
let the_same_bytes w =
  let content = "%PDF-1.7 the same bytes" in
  let id = shown w "the-same-bytes" content in
  let text = saying "Same" in
  let engine = made_with "A reader" and newer = made_with "A newer reader" in
  let add ?(replaces = Some text) ?language ?instrument by content =
    answered "the same bytes"
      (held ?language ?instrument w id content text)
      (A.add w by id (read_from ?replaces ?language ?instrument content) text)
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
  shows w id "new content has none" [] [ text ];
  Check.equal "the file of the old one's" (str text)
    (str (at_its_place w id content));
  add ~replaces:None ~language:"en" (bea w) next;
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
  Check.equal "its file" (str kept) (str (at_its_place w id content))

(* A text of a content the display had before is that content's: the resource
   shows it when it has that content again, and never in place of the present
   content's. *)
let of_an_earlier_content w =
  let first = "%PDF-1.7 as it was" in
  let second = first ^ ", drawn again" in
  let id = shown w "earlier" first in
  let turned_to = renewed w (A.person w "editor") id (place "earlier") in
  turned_to second;
  let late = saying "Late" and present = saying "Present" in
  let of_first = held ~instrument:(made_with "A slow reader") w id first late
  and of_second = held w id second present in
  answered "the present content's" of_second
    (A.add w (ada w) id (read_from second) present);
  let again =
    let stated = read_from ~instrument:(made_with "A slow reader") first in
    fun () -> A.add w (bea w) id stated late
  in
  answered "the earlier content's, added late" of_first (again ());
  answered "the late one sent again" of_first
    (Conversations.unrecorded w "the late one sent again" again);
  List.iter
    (fun (what, stated) ->
      refused w id "representation-text-replaced"
        [ ("checksum", A.sha256 late) ]
        what
        (fun () -> A.add w (ada w) id stated (saying "Later")))
    [
      ("another of the earlier content that names none", read_from first);
      ("one that names the present content's", read_from ~replaces:present first);
    ];
  let both what =
    List.iter
      (fun content ->
        let uri = text_place w id content in
        Check.equal
          (what ^ ": the storage-uri entry of each")
          (uri_entry uri id)
          (Support.present uri (A.storage_uri_entry w uri)))
      [ first; second ];
    Check.equal
      (what ^ ": the earlier content's file")
      (str late)
      (str (at_its_place w id first));
    Check.equal
      (what ^ ": the present content's file")
      (str present)
      (str (at_its_place w id second))
  in
  let as_now what =
    shows w id what [ of_second ] [ late ];
    both what
  and as_then what =
    shows w id what [ of_first ] [ present ];
    let read = A.content w ~checksum:(A.sha256 late) id in
    Check.equal (what ^ ": read by its checksum") (str late) (str read.text);
    both what
  in
  as_now "a late one added";
  from_the_log w;
  as_now "built again from the log";
  turned_to first;
  as_then "the earlier content come back";
  from_the_log w;
  as_then "built again with it back";
  turned_to second;
  as_now "the later one come back";
  Check.equal "what was added, and nothing for the content that came back"
    (`List [ held w id second present; held w id first late ])
    (recorded w id)

(* No command takes a representation out or puts a display in, but a log may
   say so, and what the resource shows follows from it. *)
let by_hand w =
  let first = "%PDF-1.7 by hand" in
  let second = first ^ ", drawn again" in
  let id = shown w "by-hand" first and uri = place "by-hand" in
  let turned_to content = renewed w (A.person w "editor") id uri content in
  let text = saying "By hand" in
  let removed bytes =
    ("yield:representation-removed", [ ("checksum", str (A.sha256 bytes)) ])
  and put_in rel format uri bytes =
    ( "yield:representation-added",
      [
        ( "representation",
          `Assoc
            [
              ("mediaType", str format);
              ("checksum", str (A.sha256 bytes));
              ("byteSize", `Int (String.length bytes));
              ("rel", str rel);
              ("storageUri", str uri);
            ] );
      ] )
  in
  let displaying = put_in "display" "application/pdf" uri in
  answered "the text" (held w id first text)
    (A.add w (ada w) id (read_from first) text);
  Representations.recorded_by_hand w id [ removed first ];
  shows w id "with no display" [] [ text ];
  Representations.recorded_by_hand w id
    [
      displaying first;
      put_in "anchored-text" anchored
        (text_place w id "nothing said")
        (saying "Read from nothing said");
    ];
  shows w id "with its display again, and a text that says no content"
    [ held w id first text ]
    [ saying "Read from nothing said" ];
  turned_to second;
  Representations.recorded_by_hand w id [ removed text ];
  turned_to first;
  shows w id "its text taken out while it had other content" [] [ text ];
  answered "one added where none is left" (held w id first text)
    (A.add w (ada w) id (read_from first) text);
  let drawn = first ^ ", by another hand" and late = saying "Late" in
  Representations.recorded_by_hand w id [ removed first; displaying drawn ];
  turned_to second;
  answered "one of a display that was put in by hand" (held w id drawn late)
    (A.add w (ada w) id (read_from drawn) late);
  shows w id "once that display has other content" [] [ late ]

let not_taken w =
  let content = "%PDF-1.7 not taken" and text = saying "No" in
  let id = shown w "not-taken" content in
  refused w id "representation-text-of-other-content" []
    "read from bytes its display never had" (fun () ->
      A.add w (ada w) id (read_from "%PDF-1.7 others") text);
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
      case
        "is beside its resource's events and is none of them, before a restart \
         and after one"
        beside_its_events;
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
        "is refused, and changes nothing, when its content has another than \
         the one it names"
        another_is_there;
      case
        "is its own content's when the display has had other content since: it \
         is recorded, and shown once that content is back"
        of_an_earlier_content;
      case
        "is what its log says of it, though a display or a text was taken out \
         by hand"
        by_hand;
      case
        "is refused for content the display never had, for a display with \
         none, and at a place its sender names"
        not_taken;
    ]
