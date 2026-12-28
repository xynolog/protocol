(* The record read by position (ARCHIVIST.md § The event log, § The HTTP
   surface): a stream's events from a sequence number on, a page at a time,
   each answer with the sequence number of the stream's last event; a stream
   of each kind read by its name; and every stream listed by it, with where it
   stands. *)

open Xynolog_conformance
open Support
open Case

(* The most events one answer holds, as the Archivist's API states it. *)
let page_size () =
  Protocol.limit Archivist "GET" "/events/resources/{resourceId}" "maxEvents"

let from first last = List.init (last - first + 1) (fun at -> first + at)

let paged events last_sequence =
  `Assoc [ ("events", `List events); ("lastSequence", `Int last_sequence) ]

let answered w stream first =
  let events, last_sequence = stream_page w stream first in
  paged events last_sequence

(* Every event of a stream from the sequence number [first] on: each page read
   from the sequence after the last one, until the stream's last. *)
let read_on w stream first =
  let rec read next =
    let events, last_sequence = stream_page w stream next in
    Check.that "a page holds at most the API's maxEvents"
      (List.length events <= page_size ());
    match List.rev events with
    | last :: _ when sequence_of last < last_sequence ->
        events @ read (sequence_of last + 1)
    | _ -> events
  in
  read first

let from_a_sequence (w : A.t) =
  let id =
    A.created w
      (World.person_did w.world "ada")
      [ ("name", "Replayed"); ("storageUri", "file://docs/replayed.md") ]
      "replayed\n"
  in
  let stream = A.Resource id in
  let editor = A.person w "editor" in
  (* An event is answered with all it holds, what it was done with too. *)
  ignore
    (A.ask editor "mark:archive" (said_with (made_with "A broom") (on id))
      : Yojson.Safe.t);
  ignore (A.ask editor "mark:unarchive" (on id) : Yojson.Safe.t);
  Check.equal "the stream"
    (numbered_as
       [ ("yield:created", 1); ("mark:archived", 2); ("mark:unarchived", 3) ])
    (numbered_events (A.stored w stream));

  Check.equal "from the first"
    (paged (A.stored w stream) 3)
    (answered w stream 1);
  says "the second, read alone"
    (Some (made_with "A broom"))
    (List.hd (fst (stream_page w stream 2)));
  Check.equal "from the third"
    (paged (List.filteri (fun at _ -> at >= 2) (A.stored w stream)) 3)
    (answered w stream 3);
  (* Past the end: no events, and where the stream stands. *)
  Check.equal "past the end" (paged [] 3) (answered w stream 4)

let long_stream (w : A.t) =
  (* A stream longer than a file, written as the Archivist writes one: its
     first file full, the rest in the next. *)
  let id = String.concat "" (String.split_on_char '-' (Fresh.uuid ())) in
  let stream = A.Resource id in
  let file = (A.layout ()).event_file in
  let per_file = file.max_events in
  let total = per_file + 5 in
  let user = World.person_did w.world "ada" in
  let line sequence_number =
    Yojson.Safe.to_string
      (`Assoc
         [
           ("type", str "mark:archived");
           ("resourceId", str id);
           ("userId", str user);
           ("version", `Int 1);
           ("payload", `Assoc []);
           ("id", str (Fresh.uuid ()));
           ("timestamp", str "2026-01-01T00:00:00.000Z");
           ("metadata", `Assoc [ ("sequenceNumber", `Int sequence_number) ]);
         ])
  in
  let write number sequences =
    A.write_file
      (A.stream_dir w stream // A.event_file_name number)
      (String.concat "" (List.map (fun n -> line n ^ "\n") sequences))
  in
  write file.first (from 1 per_file);
  write (file.first + 1) (from (per_file + 1) total);

  let page_size = page_size () in
  let events, last_sequence = stream_page w stream 1 in
  Check.equal "the first page"
    (ints (from 1 page_size))
    (ints (List.map sequence_of events));
  Check.equal "the first page's lastSequence" (`Int total) (`Int last_sequence);
  (* From the end of the first file into the second. *)
  let events, _ = stream_page w stream (per_file - 1) in
  Check.equal "across the files"
    (ints (from (per_file - 1) total))
    (ints (List.map sequence_of events));
  (* Every event, once, in order, as stored. *)
  Check.equal "every event"
    (`List (A.stored w stream))
    (`List (read_on w stream 1));
  Check.equal "past the end" (paged [] total) (answered w stream (total + 1))

(* A person whose DID has an escape in it. *)
let escaped = "grace@example.org"

(* The vocabulary's stream goes on beside the case: what a read gave is the
   stream on disk as far as the read went. *)
let each_kind (w : A.t) =
  let curator = A.person w escaped in
  Check.that "the curator's DID has an escape in it"
    (String.contains curator.did '%');
  ignore
    (A.ask curator "frame:add-entity-type"
       (`Assoc [ ("tag", str "Positioned") ])
      : Yojson.Safe.t);
  let read = read_on w Vocabulary 1 in
  Check.equal "the vocabulary's events" (`List read)
    (`List
       (List.filteri
          (fun at _ -> at < List.length read)
          (A.stored w Vocabulary)));
  let positioned =
    match
      List.find_opt
        (fun e ->
          Protocol.at e [ "payload"; "entityType" ] = Some (str "Positioned"))
        read
    with
    | Some e -> e
    | None -> failwith "the vocabulary's stream holds no Positioned"
  in
  let events, last_sequence =
    stream_page w Vocabulary (sequence_of positioned)
  in
  Check.equal "the first from it" positioned (List.hd events);
  Check.that "its lastSequence is at least its own"
    (last_sequence >= sequence_of positioned);

  (* The gateway says what a person is called when they first write. *)
  let theirs = A.Principal curator.did in
  recorded w theirs "the curator's name" (of_type "principal:profiled");
  Check.equal "a principal's events"
    (numbered_as [ ("principal:profiled", 1) ])
    (numbered_events (A.stored w theirs));
  Check.equal "a principal's events, read"
    (paged (A.stored w theirs) 1)
    (answered w theirs 1)

(* A stream that is not there: no events, and no last. *)
let absent (w : A.t) =
  List.iter
    (fun stream ->
      Check.equal (A.stream_name stream) (paged [] 0) (answered w stream 1))
    (A.Principal (World.person_did w.world "nobody")
    :: List.map (fun id -> A.Resource id) unused_ids)

let bad_requests (w : A.t) =
  let ada = World.person_did w.world "ada" in
  List.iter
    (fun (stream, error) ->
      List.iter
        (fun query ->
          holds_http_error
            (A.stream_name stream ^ query)
            error []
            (A.read_stream w stream query))
        [
          "";
          "?fromSequence=0";
          "?fromSequence=-1";
          "?fromSequence=abc";
          "?fromSequence=1.5";
        ])
    [
      (A.Resource (List.hd unused_ids), "resource-events-bad-request");
      (A.Vocabulary, "vocabulary-events-bad-request");
      (A.Principal ada, "principal-events-bad-request");
      (A.Conversation "c-1", "conversation-events-bad-request");
    ];
  (* What names no resource; what names no principal: a name for one, the
     knowledge base itself, and a DID whose escapes were not escaped; and what
     names no conversation, for its capital or as a name Windows keeps for
     itself. *)
  List.iter
    (fun (stream, error) ->
      holds_http_error (A.stream_name stream) error []
        (A.read_stream w stream (from_sequence 1)))
    [
      (A.Resource "not an id", "resource-events-bad-request");
      (A.Principal "ada", "principal-events-bad-request");
      (A.Principal w.world.kb.did, "principal-events-bad-request");
      ( A.Principal (World.person_did w.world "" ^ escaped),
        "principal-events-bad-request" );
      (A.Conversation "C-1", "conversation-events-bad-request");
      (A.Conversation "con", "conversation-events-bad-request");
    ]

(* No stream is of any other kind, nor is one read by what it is of alone. *)
let no_such_kind w =
  List.iter
    (fun name ->
      let reply = A.http w "GET" ("/events/" ^ name ^ from_sequence 1) in
      Check.equal (name ^ ": its status") (`Int 404) (`Int reply.status);
      Check.equal (name ^ ": its body") (str "") (str reply.text))
    (unused_ids
    @ [ "resources"; "principals"; "vocabulary/Person"; "things/one" ])

(* Every directory under [dir] that holds a stream's first file. *)
let rec streams_under dir =
  let entries = Array.to_list (Sys.readdir dir) in
  List.concat
    ((if List.mem (A.first_event_file ()) entries then [ dir ] else [])
    :: List.map
         (fun entry ->
           let path = dir // entry in
           if Sys.is_directory path then streams_under path else [])
         entries)

let every_stream (w : A.t) =
  let ada = World.person_did w.world "ada" in
  let once =
    A.created w ada
      [ ("name", "Once"); ("storageUri", "file://docs/once.md") ]
      "once\n"
  in
  let twice =
    A.created w ada
      [ ("name", "Twice"); ("storageUri", "file://docs/twice.md") ]
      "twice\n"
  in
  let editor = A.person w escaped in
  ignore (A.ask editor "mark:archive" (on twice) : Yojson.Safe.t);
  recorded w (Principal editor.did) "the editor's name"
    (of_type "principal:profiled");
  let empty = A.Resource (String.make 32 'e') in
  A.write_file (A.stream_dir w empty // A.first_event_file ()) "";

  (* Streams are begun and go on beside the case, and none ends: what is on
     disk stands between what was listed before and what is listed after. *)
  let before = A.streams w in
  let on_disk =
    List.filter_map
      (fun dir ->
        match A.read_file (dir // A.first_event_file ()) with
        | "" -> None
        | lines ->
            let first = List.hd (String.split_on_char '\n' lines) in
            let stream = A.stream_of (Yojson.Safe.from_string first) in
            Check.equal "where the stream of an event is" (str dir)
              (str (A.stream_dir w stream));
            let last = last (A.stream_name stream) (A.stored w stream) in
            Some (stream, sequence_of last))
      (streams_under (w.dirs.root // (A.layout ()).folder))
  in
  let after = A.streams w in
  let names listing =
    List.map (fun (stream, _) -> A.stream_name stream) listing
  in
  Check.equal "the streams listed once"
    (strs (List.sort_uniq compare (names after)))
    (strs (sorted (names after)));
  let stands listing stream =
    Option.value (List.assoc_opt stream listing) ~default:0
  in
  List.iter
    (fun (stream, last_sequence) ->
      let name = A.stream_name stream in
      Check.that
        (name ^ " stood no further when it was listed")
        (stands before stream <= last_sequence);
      Check.that
        (name ^ " is listed, and stands as far")
        (last_sequence <= stands after stream))
    on_disk;
  Check.equal "the streams listed that are not on disk" (`List [])
    (strs
       (List.filter
          (fun name -> not (List.mem name (names on_disk)))
          (names before)));
  List.iter
    (fun (what, last_sequence, stream) ->
      Check.equal what (`Int last_sequence) (`Int (stands before stream)))
    [
      ("once's", 1, Resource once);
      ("twice's", 2, Resource twice);
      ("the editor's", 1, Principal editor.did);
      ("one with no event", 0, empty);
    ];
  Check.that "the vocabulary is listed" (stands before Vocabulary > 0)

let tests implementations =
  with_archivist implementations "the record read by position"
    [
      case
        "serves a stream's stored events from a sequence on, with the sequence \
         number of its last event"
        from_a_sequence;
      case
        "serves a long stream a page at a time, across the files it is kept in"
        long_stream;
      case
        "reads the vocabulary's stream, and a principal's by their DID, as it \
         reads a resource's"
        each_kind;
      case "answers a stream that is not there with no events" absent;
      case
        "refuses a sequence number that is not one, and an id that is not of \
         the stream's kind"
        bad_requests;
      case "answers 404, with no body, for a stream of no kind there is"
        no_such_kind;
      case
        "lists every stream of the log that has an event, by its name, with \
         the sequence number of its last"
        every_stream;
    ]
