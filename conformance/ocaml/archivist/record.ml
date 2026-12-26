(* The record across restarts (ARCHIVIST.md § The record on disk, § Boot and
   shutdown): what survives, what is rebuilt, what is reaped, how a log written
   before is read, what a line cut short costs, and what a flush that fails
   does. *)

open Xynolog_conformance
open Support
open Case

let text = "The record survives the process that keeps it.\n"

(* A resource ada uploaded as [name], and the annotation grace made on it. *)
let annotated (w : A.t) name =
  let id =
    A.created w
      (World.person_did w.world "ada")
      [
        ("name", name);
        ( "storageUri",
          Printf.sprintf "file://survives/%s.md"
            (String.map (function ' ' -> '-' | c -> c) name) );
      ]
      text
  in
  (id, marked (A.person w "grace") id (highlight id "record" 4))

let shard_table _ =
  List.iter
    (fun (c : Xynolog_protocol.Tables.Archivist_shard_cases.cases_item) ->
      Check.equal c.key (str c.shard) (str (A.shard_of c.key)))
    (Protocol.tables ()).archivist_shard_cases.cases

let numbered w =
  let id, _ = annotated w "numbered" in
  let editor () = A.person w "editor" in
  let _, namer = World.agent w.A.world "numbered" in
  let named name =
    let did = writes_called w ~called:name "numbered" ("Numbered " ^ name) in
    recorded w (Principal did) ("the name " ^ name) (fun e ->
        Check.at e [ "payload"; "name" ] = str name)
  in
  named "First";
  A.restart w;
  ignore (A.ask (editor ()) "mark:archive" (on id) : Yojson.Safe.t);
  named "Second";
  A.crash_and_restart w;
  ignore (A.ask (editor ()) "mark:unarchive" (on id) : Yojson.Safe.t);
  named "Third";
  Check.equal "the stream's events, numbered"
    (numbered_as
       [
         ("yield:created", 1);
         ("mark:added", 2);
         ("mark:archived", 3);
         ("mark:unarchived", 4);
       ])
    (numbered_events (A.stored w (Resource id)));
  Check.equal "the stream's files"
    (strs [ A.first_event_file () ])
    (strs (A.stream_files w (Resource id)));
  let view = view w id in
  Check.equal "the view's last sequence" (`Int 4)
    (Check.at view [ "lastSequence" ]);
  Check.equal "whether the view's resource is archived" (`Bool false)
    (Check.at view [ "resource"; "archived" ]);
  Check.equal "the view's annotations' version" (`Int 4)
    (Check.at view [ "annotations"; "version" ]);
  Check.equal "a principal's events, numbered"
    (numbered_as (List.map (fun n -> ("principal:profiled", n)) [ 1; 2; 3 ]))
    (numbered_events (A.stored w (Principal namer)));
  (* The vocabulary's stream too: it is seeded once, and numbered on. *)
  let curator = A.person w "curator" in
  ignore
    (A.ask curator "frame:add-entity-type" (`Assoc [ ("tag", str "Restarted") ])
      : Yojson.Safe.t);
  let added =
    List.filter (of_type "frame:entity-type-added") (A.stored w Vocabulary)
  in
  let entity_type_of e = Protocol.at e [ "payload"; "entityType" ] in
  List.iter
    (fun entity_type ->
      Check.equal
        (Printf.sprintf "the times %s was added" entity_type)
        (`Int 1)
        (`Int
           (List.length
              (List.filter
                 (fun e -> entity_type_of e = Some (str entity_type))
                 added))))
    (Protocol.tables ()).archivist_default_entity_types.entity_types;
  Check.equal "the entity type added last" (str "Restarted")
    (present "an added entity type"
       (entity_type_of (last "the entity types added" added)))

let projections w =
  List.map
    (fun (file : A.Layout.files_item) ->
      (file.name, present file.name (A.projection w file.name)))
    (A.layout ()).projections.files

let rebuilt (w : A.t) =
  let id, annotation_id = annotated w "rebuilt" in
  let indexer = A.sidecar w ~called:"The Indexer" "indexer" in
  let added client =
    `List
      [
        A.ask client "frame:add-tag-schema"
          (`Assoc
             [
               ( "schema",
                 `Assoc
                   [
                     ("id", str "rebuilt");
                     ("name", str "Rebuilt");
                     ("description", str "Survives");
                     ("domain", str "general");
                     ("tags", `List []);
                   ] );
             ]);
        A.ask client "frame:add-entity-type" (`Assoc [ ("tag", str "Indexed") ]);
      ]
  in
  Check.equal "the answers to what is added"
    (`List [ changed true; changed true ])
    (added indexer);
  ignore
    (A.fact indexer "principal:profiled" ~matches:(fun e ->
         Protocol.at e [ "payload"; "name" ] = Some (str "The Indexer"))
      : Yojson.Safe.t);
  let uri = "file://survives/rebuilt.md" in
  let view_before = view w id in
  let before = projections w in
  let entry = present "the storage-uri entry" (A.storage_uri_entry w uri) in
  Check.equal "the storage-uri entry" (uri_entry uri id) entry;
  ignore (Archivist.stop w.archivist : int option);
  Array.iter
    (fun entry -> Gateway.remove (w.dirs.state_home // entry))
    (Sys.readdir w.dirs.state_home);
  A.restart w;
  Check.equal "the view, rebuilt" view_before (view w id);
  List.iter2
    (fun (name, was) (_, is) -> Check.equal (name ^ ", rebuilt") was is)
    before (projections w);
  Check.equal "the storage-uri entry, rebuilt" entry
    (present "the storage-uri entry" (A.storage_uri_entry w uri));
  let reader = A.person w "reader" in
  Check.equal "the annotation's id" (str annotation_id)
    (Check.at
       (A.ask reader "browse:annotation-requested"
          (`Assoc
             [ ("resourceId", str id); ("annotationId", str annotation_id) ]))
       [ "annotation"; "id" ]);
  Check.equal "the answers to what was added before the rebuild"
    (`List [ changed false; changed false ])
    (added reader);
  (* A rebuild publishes nothing: no event of a resource reaches a stream
     opened after it. *)
  Check.equal "the facts of a resource the reader's stream carried" (`List [])
    (`List
       (List.filter
          (fun e -> Protocol.at e [ "resourceId" ] <> None)
          (A.facts reader)))

(* With the Archivist stopped, rename the resource [id]'s view to [name],
   and put a copy of it beside it as the view of [orphan_id], which has no
   stream: the orphan's path. *)
let tampered (w : A.t) id ~name ~orphan_id =
  let good = A.read_file (A.view_path w id) in
  let orphan = A.view_path w orphan_id in
  ignore (Archivist.stop w.archivist : int option);
  A.write_file (A.view_path w id)
    (Yojson.Safe.pretty_to_string
       (Edit.set_at [ "resource"; "name" ] (str name)
          (Yojson.Safe.from_string good)));
  A.write_file orphan
    (Re.replace_string (Re.compile (Re.str id)) ~by:orphan_id good);
  orphan

let repeated pair = String.concat "" (List.init 16 (fun _ -> pair))
let view_name w id = Check.at (view w id) [ "resource"; "name" ]

let corrected w =
  let id, _ = annotated w "corrected" in
  let orphan = tampered w id ~name:"tampered with" ~orphan_id:(repeated "0f") in
  A.restart w;
  Check.equal "the view's name" (str "corrected") (view_name w id);
  Check.that "the orphan's view is reaped" (not (Sys.file_exists orphan))

let skipped w =
  let id, _ = annotated w "skipped" in
  let orphan = tampered w id ~name:"left as found" ~orphan_id:(repeated "0e") in
  A.without_a_rebuild w (fun () ->
      let reader = A.person w "reader" in
      Check.equal "the resource's name, as found" (str "left as found")
        (Check.at
           (A.ask reader "browse:resource-requested" (on id))
           [ "resource"; "name" ]);
      Check.that "the orphan's view is kept" (Sys.file_exists orphan));
  Check.equal "the view's name, rebuilt" (str "skipped") (view_name w id);
  Check.that "the orphan's view is reaped" (not (Sys.file_exists orphan))

(* The members a json log line starts with: its level's, and its
   message's. *)
let level_and_message () =
  match (Protocol.tables ()).service_telemetry_log_lines.logger.json.first with
  | [ level; message ] -> (level, message)
  | _ -> failwith "the json line names other than a level and a message first"

(* The lines of the Archivist's stdout that log the message [row], each one
   JSON object, as definitions/tables/service_telemetry/log_lines.ml says. *)
let logged_lines (w : A.t) (row : M.logged_item) =
  let _, message_key = level_and_message () in
  List.filter
    (fun line -> Protocol.at line [ message_key ] = Some (str row.message))
    (List.map
       (fun line ->
         match Yojson.Safe.from_string line with
         | `Assoc _ as json -> json
         | _ -> failwith ("a line that is not one JSON object: " ^ line)
         | exception Yojson.Json_error why ->
             failwith
               (Printf.sprintf "a line that is not JSON (%s): %s" why line))
       (Dynarray.to_list w.archivist.process.stdout))

(* Fail unless the Archivist has logged each of the lines [numbers] of the log
   file [file] as no event, in that order, and no other line of any file. *)
let logs_no_events w file numbers =
  let row = logged "not-an-event" in
  let level_key, _ = level_and_message () in
  let logging = logged_lines w row in
  Check.equal
    (Printf.sprintf "the lines logging %S" row.message)
    (`Int (List.length numbers))
    (`Int (List.length logging));
  List.iter2
    (fun line number ->
      Check.equal "the line's level"
        (str (M.log_level_value row.level))
        (Check.at line [ level_key ]);
      List.iter
        (fun (field, form) ->
          Check.equal
            (Printf.sprintf "the line's %s" field)
            (str
               (filled form [ ("path", file); ("line", string_of_int number) ]))
            (Check.at line [ field ]))
        row.fields)
    logging numbers

(* Add [text] to the end of the file at [path]. *)
let add_to path text =
  Out_channel.with_open_gen [ Open_append; Open_binary ] 0o644 path (fun out ->
      output_string out text)

(* The members every stored event has. *)
let every_events_members () =
  match Protocol.component Gateway "StoredEventResponse" with
  | Schema { required = Some required; _ } -> required
  | _ -> failwith "definitions/ requires no member of a stored event"

(* [event] without each of the members every event has, and with two that are not
   what they must be. *)
let incomplete event =
  List.map
    (fun member -> Edit.remove_at [ member ] event)
    (every_events_members ())
  @ [
      Edit.set_at [ "payload" ] (str "a text") event;
      Edit.set_at [ "metadata" ] (`Assoc []) event;
    ]

let as_found (w : A.t) =
  let id, annotation_id = annotated w "as found" in
  let file = A.stream_dir w (Resource id) // A.first_event_file () in
  (* JSON, and no event: it states no `type` of its own, and what it holds
     under `event` is not read. *)
  let untyped =
    `Assoc
      [
        ( "event",
          `Assoc
            [
              ("type", str "mark:archived");
              ("resourceId", str id);
              ("userId", str (World.person_did w.world "ada"));
              ("version", `Int 1);
              ("payload", `Assoc []);
              ("id", str "6f1e2d3c-4b5a-4c6d-8e7f-0a1b2c3d4e5f");
              ("timestamp", str "2026-02-02T02:02:02.002Z");
            ] );
        ("metadata", `Assoc [ ("sequenceNumber", `Int 9) ]);
      ]
  in
  let no_events =
    untyped
    :: incomplete
         (Yojson.Safe.from_string
            (last "the stream's lines" (A.stream_lines w (Resource id))))
  in
  ignore (Archivist.stop w.archivist : int option);
  add_to file
    ("\nthis line is not JSON\n"
    ^ String.concat ""
        (List.map (fun line -> Yojson.Safe.to_string line ^ "\n") no_events));
  A.restart w;
  let view = view w id in
  Check.equal "the view's last sequence" (`Int 2)
    (Check.at view [ "lastSequence" ]);
  Check.equal "whether the view's resource is archived" (`Bool false)
    (Check.at view [ "resource"; "archived" ]);
  let replayed, _ = stream_page w (Resource id) 1 in
  Check.equal "the events replayed"
    (numbered_as [ ("yield:created", 1); ("mark:added", 2) ])
    (numbered_events replayed);
  logs_no_events w file
    (List.init (1 + List.length no_events) (fun at -> 4 + at));
  let editor = A.person w "editor" in
  let history =
    A.ask editor "browse:annotation-history-requested"
      (`Assoc [ ("resourceId", str id); ("annotationId", str annotation_id) ])
  in
  Check.equal "the annotation's history" (strs [ "mark:added" ])
    (types_of (Check.list history [ "events" ]));
  (* The next event follows the last one read, whatever number a skipped
     line carries. *)
  ignore (A.ask editor "mark:archive" (on id) : Yojson.Safe.t);
  let lines = A.stream_lines w (Resource id) in
  Check.equal "the event appended next"
    (numbered_as [ ("mark:archived", 3) ])
    (numbered_events
       [ Yojson.Safe.from_string (last "the stream's lines" lines) ])

(* A log may hold an annotation that was added with an empty list, from before
   the schema refused one. *)
let added_with_an_empty_list (w : A.t) =
  let id, _ = annotated w "with an empty list" in
  let older_id = "ann-with-an-empty-list" in
  let older =
    Yojson.Safe.from_string
      (last "the stream's lines" (A.stream_lines w (Resource id)))
    |> Edit.set_at [ "id" ] (str "6f1e2d3c-4b5a-4c6d-8e7f-0a1b2c3d4e5f")
    |> Edit.set_at [ "metadata"; "sequenceNumber" ] (`Int 3)
    |> Edit.set_at [ "payload"; "annotation"; "id" ] (str older_id)
    |> Edit.set_at [ "payload"; "annotation"; "body" ] (`List [])
  in
  ignore (Archivist.stop w.archivist : int option);
  add_to
    (A.stream_dir w (Resource id) // A.first_event_file ())
    (Yojson.Safe.to_string older ^ "\n");
  A.restart w;
  let has_none what annotation =
    Check.equal (what ^ ": its id") (str older_id)
      (Check.at annotation [ "id" ]);
    lacks what annotation [ "body" ]
  in
  has_none "the view's annotation"
    (last "the view's annotations"
       (Check.list (view w id) [ "annotations"; "annotations" ]));
  has_none "the annotation read alone"
    (Check.at
       (A.ask (A.person w "reader") "browse:annotation-requested"
          (`Assoc [ ("resourceId", str id); ("annotationId", str older_id) ]))
       [ "annotation" ])

(* A link to itself in [path]'s place: nobody can read it, or list it. *)
let lead_nowhere path = Unix.symlink (Filename.basename path) path

(* Each view is written over, or its file replaced, while the Archivist runs. What
   it would say is in the log, and the next event writes it again. *)
let unreadable_views (w : A.t) =
  let owner = A.person w "owner" in
  let of_one_no_longer_read name breaking =
    let id, annotation_id = annotated w name in
    let path = A.view_path w id in
    breaking path;
    let reply = A.content w id in
    Check.equal (name ^ ": the content's status") (`Int 200) (`Int reply.status);
    Check.equal (name ^ ": the content") (str text) (str reply.text);
    logs_naming w path;
    Check.equal
      (name ^ ": the annotations")
      (strs [ annotation_id ])
      (ids (Check.list (present name (A.annotations w id)) [ "annotations" ]));
    Check.equal
      (name ^ ": the annotation read alone")
      (str annotation_id)
      (Check.at
         (A.ask owner "browse:annotation-requested"
            (`Assoc
               [ ("resourceId", str id); ("annotationId", str annotation_id) ]))
         [ "annotation"; "id" ]);
    Check.that
      (name ^ ": it is among the resources")
      (List.exists
         (fun resource -> Check.at resource [ "@id" ] = str id)
         (Check.list
            (A.ask owner "browse:resources-requested" (`Assoc []))
            [ "resources" ]));
    ignore (A.ask owner "mark:archive" (on id) : Yojson.Safe.t);
    Check.like
      (name ^ ": the view, written again")
      (`Assoc
         [
           ("lastSequence", `Int 3);
           ("resource", `Assoc [ ("@id", str id); ("archived", `Bool true) ]);
         ])
      (view w id)
  in
  of_one_no_longer_read "a view cut short" (fun path ->
      let whole = A.read_file path in
      A.write_file path (String.sub whole 0 (String.length whole / 2)));
  of_one_no_longer_read "a view that is a list" (fun path ->
      A.write_file path "[]");
  of_one_no_longer_read "a view with nothing in it" (fun path ->
      A.write_file path "{}");
  of_one_no_longer_read "a view that leads nowhere" (fun path ->
      Sys.remove path;
      lead_nowhere path)

(* Do [run] with the Archivist started while nobody can read the stream of [id],
   and start it again once it can be read, whatever comes of [run]. *)
let with_a_stream_unread (w : A.t) id run =
  let file = A.stream_dir w (Resource id) // A.first_event_file () in
  let held = A.read_file file in
  ignore (Archivist.stop w.archivist : int option);
  Sys.remove file;
  lead_nowhere file;
  Fun.protect
    ~finally:(fun () ->
      Sys.remove file;
      A.write_file file held;
      A.restart w)
    (fun () ->
      A.restart w;
      run ())

(* What its files' places are, a resource's view says when its stream cannot. *)
let unread_and_kept (w : A.t) =
  let id, _ = annotated w "unread" in
  let uri = "file://survives/unread.md" in
  let held what =
    Check.equal (what ^ ": the view's name") (str "unread") (view_name w id);
    Check.equal
      (what ^ ": the storage-uri entry")
      (uri_entry uri id)
      (present (what ^ ": the storage-uri entry") (A.storage_uri_entry w uri))
  in
  with_a_stream_unread w id (fun () ->
      held "with the stream unread";
      Check.containing "the folder's files"
        [
          ("path", str "survives/unread.md");
          ("tracked", `Bool true);
          ("resourceId", str id);
        ]
        (Check.list
           (A.ask (A.person w "reader") "browse:directory-requested"
              (`Assoc [ ("path", str "survives") ]))
           [ "entries" ]);
      (* With the file gone, only the entry says that the place is held. *)
      Sys.remove (A.content_path w uri);
      holds_http_error "an upload for its place" "upload-place-taken"
        [ ("uri", uri) ]
        (A.upload w
           (World.person_did w.world "ada")
           [ ("name", "Another"); ("storageUri", uri) ]
           "Another text.\n"));
  held "rebuilt"

(* A list of what could be read would say that the rest is not there. An
   Archivist that has to read the views cannot answer, and one that does not
   have to answers in full. *)
let unlistable_views (w : A.t) =
  let reader = A.person w "reader" in
  let id, _ = annotated w "listed" in
  let shard = Filename.dirname (A.view_path w id) in
  let aside = w.dirs.state_home // "aside" in
  Sys.rename shard aside;
  lead_nowhere shard;
  Fun.protect
    ~finally:(fun () ->
      Sys.remove shard;
      Sys.rename aside shard)
    (fun () ->
      List.iter
        (fun (operation, asked, listed, resource) ->
          let already = lines_naming w shard in
          let answer = A.request reader operation (`Assoc asked) in
          if answer.ok then
            Check.containing
              (operation ^ ": the " ^ listed)
              resource
              (Check.list answer.response [ listed ])
          else logs_naming ~already w shard)
        [
          ("browse:resources-requested", [], "resources", [ ("@id", str id) ]);
          ( "browse:directory-requested",
            [ ("path", str "survives") ],
            "entries",
            [
              ("path", str "survives/listed.md");
              ("tracked", `Bool true);
              ("resourceId", str id);
            ] );
        ])

(* Where a line is cut: before its first 書, a letter of three bytes, or
   after that letter's first byte. Or none of it is there, and its room in the
   file is: zeros, as a machine that lost power may leave. *)
type cut = Between_letters | Inside_a_letter | To_zeros

(* What the next event after a cut line is appended by. *)
type appender = Whose_write_failed | Started_since

(* Two names that hold the letter a line is cut at. *)
let draft = "下書き"
let fair_copy = "清書"

(* What is left of [line], cut so. *)
let left_of line cut =
  let letter =
    match Re.exec_opt (Re.compile (Re.str "書")) line with
    | Some found -> Re.Group.start found 0
    | None -> failwith (line ^ " holds no 書")
  in
  let left =
    match cut with
    | Between_letters -> String.sub line 0 letter
    | Inside_a_letter -> String.sub line 0 (letter + 1)
    | To_zeros -> String.make (String.length line) '\000'
  in
  Check.equal "whether what is left is UTF-8"
    (`Bool (cut <> Inside_a_letter))
    (`Bool (String.is_valid_utf_8 left));
  left

(* A write to [stream] is cut short, and the next event there is the one [c]
   asks for with [operation] and [payload], of the kind of the stream's last.
   Where the process whose write failed appends it, that write was of the same
   request, and was refused. What is left of the cut line is then a line of its
   own and no event, and every event is there, under its number, before a
   restart and after one. *)
let cut_short w stream cut appender c operation payload =
  let file = A.stream_dir w stream // A.first_event_file () in
  let lines = A.stream_lines w stream in
  let left = left_of (last "the stream's lines" lines) cut in
  (match appender with
  | Whose_write_failed ->
      (* No disk is full here. A directory in the file's place fails the write
         too, and the file is then put back as a full disk leaves it. *)
      let whole = A.read_file file in
      Sys.remove file;
      Sys.mkdir file 0o755;
      Fun.protect
        ~finally:(fun () ->
          Sys.rmdir file;
          A.write_file file (whole ^ left))
        (fun () -> ignore (A.refused c operation payload : string))
  | Started_since ->
      ignore (Archivist.stop w.A.archivist : int option);
      add_to file left;
      A.restart w);
  ignore (A.ask c operation payload : Yojson.Safe.t);
  let held = List.length lines in
  let now = A.stream_lines w stream in
  let appended = last "the stream's lines" now in
  Check.equal "the lines there were" (strs lines) (strs (List.take held now));
  Check.equal "what is left of the cut line, and the line after it"
    (strs [ left; appended ])
    (strs (List.drop held now));
  let events = List.map Yojson.Safe.from_string (lines @ [ appended ]) in
  let count = List.length events in
  Check.equal "the events' numbers"
    (ints (List.init count succ))
    (ints (List.map sequence_of events));
  let served whence =
    let page, last_sequence = stream_page w stream 1 in
    Check.equal ("the events served " ^ whence) (`List events) (`List page);
    Check.equal
      ("the last sequence served " ^ whence)
      (`Int count) (`Int last_sequence);
    Check.equal
      ("the last sequence listed " ^ whence)
      (`Int count)
      (match List.assoc_opt stream (A.streams w) with
      | Some last_sequence -> `Int last_sequence
      | None -> `Null)
  in
  served "by the process that appended the last";
  A.restart w;
  served "after a restart";
  logs_no_events w file [ held + 1 ]

let cut_in_a_resource cut appender (w : A.t) =
  let id =
    A.created w
      (World.person_did w.world "ada")
      (fields "Cut short" "file://survives/cut-short.md")
      text
  in
  let importer = A.person w "importer" in
  let comment words =
    whole text id "record"
      ~extra:
        [
          ("motivation", str "commenting");
          ( "body",
            `Assoc
              [
                ("type", str "TextualBody");
                ("value", str words);
                ("purpose", str "commenting");
              ] );
        ]
  in
  let first = comment draft and second = comment fair_copy in
  ignore (A.ask importer "mark:commit" (commit id [ first ]) : Yojson.Safe.t);
  cut_short w (Resource id) cut appender importer "mark:commit"
    (commit id [ second ]);
  Check.equal "the resource's annotations, after a restart"
    (ids [ first; second ])
    (ids
       (Check.list
          (present "the resource" (A.annotations w id))
          [ "annotations" ]))

let cut_in_the_vocabulary appender w =
  let curator = A.person w "curator" in
  let add tag = `Assoc [ ("tag", str tag) ] in
  ignore (A.ask curator "frame:add-entity-type" (add draft) : Yojson.Safe.t);
  cut_short w Vocabulary Inside_a_letter appender curator
    "frame:add-entity-type" (add fair_copy);
  let entity_types =
    Check.list
      (A.ask curator "browse:entity-types-requested" (`Assoc []))
      [ "entityTypes" ]
  in
  List.iter
    (fun tag ->
      Check.that
        (tag ^ " is an entity type after a restart")
        (List.mem (str tag) entity_types))
    [ draft; fair_copy ]

(* No disk refuses anything here. A link to /dev/null in the file's place takes
   the write as a disk with room does, and fails the flush: there is nothing
   there to flush to. An Archivist that never flushes answers. *)
let unflushed (w : A.t) =
  let id, _ = annotated w "unflushed" in
  let file = A.stream_dir w (Resource id) // A.first_event_file () in
  let lines = A.stream_lines w (Resource id) in
  let whole = A.read_file file in
  let editor = A.person w "editor" ~channels:[ "mark:archived" ] in
  let correlation_id = Fresh.uuid () in
  let from = Dynarray.length editor.stream.messages in
  let shown () =
    List.filteri
      (fun at (_ : Bus_stream.message) -> at >= from)
      (Dynarray.to_list editor.stream.messages)
    |> List.filter_map (fun (m : Bus_stream.message) ->
        match m.frame with
        | Some f
          when f.channel = "mark:archived"
               || f.correlation_id = Some correlation_id ->
            Some f.channel
        | _ -> None)
  in
  Sys.remove file;
  Unix.symlink "/dev/null" file;
  let code =
    Fun.protect
      ~finally:(fun () ->
        Sys.remove file;
        A.write_file file whole)
      (fun () ->
        A.emit editor ~correlation_id "mark:archive" (on id);
        Run.eventually "the Archivist to end, its flush having failed" 20.0
          (fun () ->
            match shown () with
            | [] when Process.running w.archivist.process -> None
            | [] -> Some (Archivist.stop w.archivist)
            | channels ->
                failwith
                  ("what no disk has was sent on "
                  ^ String.concat " and " channels)))
  in
  Check.equal "its exit code" (`Int 1)
    (match code with Some code -> `Int code | None -> `Null);
  Check.equal "what was sent of the event" (strs []) (strs (shown ()));
  A.restart w;
  let editor = A.person w "editor" in
  ignore (A.ask editor "mark:archive" (on id) : Yojson.Safe.t);
  let now = A.stream_lines w (Resource id) in
  Check.equal "the lines there were" (strs lines)
    (strs (List.take (List.length lines) now));
  Check.equal "the event, asked for again"
    (numbered_as [ ("mark:archived", 3) ])
    (numbered_events
       (List.map Yojson.Safe.from_string (List.drop (List.length lines) now)))

(* No caller names a hidden place, and the record may hold a file in one all the
   same, from before that was so. *)
let held_in_a_hidden_place (w : A.t) =
  let id, _ = annotated w "shown" in
  let place = "file://survives/shown.md"
  and hidden = "file://survives/.shown.md" in
  let file = A.stream_dir w (Resource id) // A.first_event_file () in
  let lines = A.stream_lines w (Resource id) in
  ignore (Archivist.stop w.archivist : int option);
  Sys.rename (A.content_path w place) (A.content_path w hidden);
  A.write_file file
    (String.concat ""
       (List.map
          (fun line ->
            let event = Yojson.Safe.from_string line in
            let event =
              if of_type "yield:created" event then
                Edit.set_at [ "payload"; "storageUri" ] (str hidden) event
              else event
            in
            Yojson.Safe.to_string event ^ "\n")
          lines));
  A.restart w;
  Check.equal "the storage-uri entry" (uri_entry hidden id)
    (present "the storage-uri entry" (A.storage_uri_entry w hidden));
  let reply = A.content w id in
  Check.equal "the content's status" (`Int 200) (`Int reply.status);
  Check.equal "the content" (str text) (str reply.text);
  let owner = A.person w "owner" in
  let token =
    A.string_member "token" (A.ask owner "yield:clone-token-requested" (on id))
  in
  let copy =
    A.created w owner.did
      [
        ("name", "Shown again");
        ("storageUri", "file://survives/shown-again.md");
        ("cloneToken", token);
      ]
      text
  in
  Check.like "the copy's event"
    (`Assoc
       [
         ("type", str "yield:cloned");
         ("payload", `Assoc [ ("parentResourceId", str id) ]);
       ])
    (List.hd (A.stored w (Resource copy)));
  let held = A.stream_lines w (Resource id) in
  Check.equal "new content for it"
    (str (refusal "storage-uri-hidden" [ ("uri", hidden) ]))
    (str (A.refused owner "yield:update" (new_content id hidden text)));
  Check.equal "the resource's stream"
    (`List (List.map str held))
    (`List (List.map str (A.stream_lines w (Resource id))))

let tokened w =
  let id, _ = annotated w "tokened" in
  let cloner = A.person w "cloner" in
  let token =
    A.string_member "token" (A.ask cloner "yield:clone-token-requested" (on id))
  in
  let with_token = `Assoc [ ("token", str token) ] in
  Check.equal "the clone's source" (str id)
    (Check.at
       (A.ask cloner "yield:clone-resource-requested" with_token)
       [ "sourceResource"; "@id" ]);
  A.restart w;
  Check.equal "the refusal of the token, after a restart"
    (str (refusal "invalid-token" []))
    (str
       (A.refused (A.person w "cloner") "yield:clone-resource-requested"
          with_token))

let title = "the record, across restarts"

(* The cases that take a stream's file away, each in a world of its own: an
   Archivist that does not get over one may not start on that log again. No git
   runs there, which would look for the file while it is away. *)
let cases_without_the_file implementations =
  let appenders =
    [
      (Whose_write_failed, "in the process whose write failed");
      (Started_since, "after a restart");
    ]
  in
  let cuts appender =
    [
      (Between_letters, "short between two letters");
      (Inside_a_letter, "short inside a letter");
    ]
    @
    match appender with
    | Whose_write_failed -> []
    | Started_since -> [ (To_zeros, "to zeros") ]
  in
  List.map
    (fun c ->
      Case.test ~category:[ title ] c (fun () ->
          own_world implementations ~git_sync:false c.run))
    (List.concat_map
       (fun (appender, whence) ->
         List.map
           (fun (cut, where) ->
             case
               (Printf.sprintf
                  "ends a line cut %s before the next event, %s, and loses no \
                   other"
                  where whence)
               (cut_in_a_resource cut appender))
           (cuts appender)
         @ [
             case
               (Printf.sprintf
                  "ends a line of the vocabulary cut short inside a letter \
                   before the next event, %s, and starts again"
                  whence)
               (cut_in_the_vocabulary appender);
           ])
       appenders
    @ [
        case
          "ends when an event cannot be flushed, having neither answered nor \
           published it, and records it when it is sent again"
          unflushed;
      ])

let tests implementations =
  with_archivist implementations title
    [
      case "agrees with the shard table" shard_table;
      case
        "numbers a stream on from where it stopped, after a stop and after a \
         crash"
        numbered;
      case
        "rebuilds every view and projection from the log when the state volume \
         is emptied"
        rebuilt;
      case
        "rebuilds a view that is wrong, and reaps a view whose resource has no \
         stream"
        corrected;
      case
        "serves the views it finds, rebuilding and reaping nothing, when told \
         to skip the rebuild"
        skipped;
      case
        "reads a log as it finds it: blank lines skipped, and a line that is \
         not an event logged and skipped"
        as_found;
      case
        "gives an annotation no body where the log adds it with an empty list"
        added_with_an_empty_list;
      case
        "answers from the log for a view that cannot be read, logs which it \
         is, and writes it again at the next event"
        unreadable_views;
      case
        "keeps the view of a resource whose stream cannot be read, and the \
         places of its files"
        unread_and_kept;
      case
        "leaves no resource out of a list when the views cannot be listed: it \
         is in the answer, or the list is refused and that is logged"
        unlistable_views;
      case
        "reads and clones a file the record holds in a hidden place, and takes \
         no new content for it there"
        held_in_a_hidden_place;
      case "keeps a clone token only as long as the process" tokened;
    ]
  @ cases_without_the_file implementations
