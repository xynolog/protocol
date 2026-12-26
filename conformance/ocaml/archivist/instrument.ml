(* What an act was done with (ARCHIVIST.md § What it was done with, § How each
   event changes the views, § The HTTP surface): what a sender says they did a
   thing with, recorded on each event the act appends and shown on what that
   event made, and refused of an upload when it cannot be recorded. What a
   repeat says is idempotency.ml's, what a copy shows clone.ml's, and an
   annotation that says it of itself annotations.ml's. *)

open Xynolog_conformance
open Support
open Case

let text = "A thing shows what it was made with.\n"

(* No payload repeats what its event says. *)
let said_once what event =
  List.iter
    (fun within -> lacks what event [ "payload"; within; "instrument" ])
    [ "annotation"; "representation" ];
  lacks what event [ "payload"; "instrument" ]

(* ── Recorded ─────────────────────────────────────────────────────── *)

(* What the commands below act on, as the Archivist of [w] recorded it. *)
type scene = {
  w : A.t;
  id : string;  (** The resource most of them act on. *)
  reference : Yojson.Safe.t;  (** An annotation of it. *)
  copied : string;  (** The resource the copy is made of, by its [token]. *)
  token : string;
  conversation : string;  (** A conversation nothing is said in yet. *)
}

let kind n = List.nth (entity_types 3) n
let uri name = Printf.sprintf "file://acts/%s.md" name

(* The members of a command that takes the file [name], which is written. *)
let stored scene name bytes =
  A.write scene.w (uri name) bytes;
  [
    ("storageUri", str (uri name));
    ("contentChecksum", str (A.sha256 bytes));
    ("byteSize", `Int (String.length bytes));
  ]

let of_it scene members = `Assoc (("resourceId", str scene.id) :: members)

let of_reference scene members =
  of_it scene (("annotationId", str (id_of scene.reference)) :: members)

let anew scene name members =
  `Assoc
    ([ ("name", str name); ("format", str "text/markdown") ]
    @ stored scene name text @ members)

(* The streams a command writes in: the resource's, the vocabulary's, the
   conversation's, or that of the resource its answer names and others. *)
let there scene _ = [ A.Resource scene.id ]
let in_the_vocabulary _ _ = [ A.Vocabulary ]
let in_the_conversation scene _ = [ A.Conversation scene.conversation ]

let in_the_new others answer =
  A.Resource (A.string_member "resourceId" answer) :: others

(* Each command that may say what it was sent with, in the order they are
   sent, and that is answered: what it says, the streams it writes in, and
   the type of each event it appends. *)
let commands =
  [
    ( "mark:create-request",
      (fun s -> of_it s [ ("request", highlight s.id "shows" 8) ]),
      there,
      [ "mark:added" ] );
    ( "mark:commit",
      (fun s -> commit s.id [ whole text s.id "what"; whole text s.id "made" ]),
      there,
      [ "mark:added"; "mark:added" ] );
    ( "bind:update-body",
      (fun s ->
        of_reference s
          [
            ( "operations",
              `List
                [
                  `Assoc
                    [
                      ("op", str "add");
                      ( "item",
                        `Assoc
                          [
                            ("type", str "TextualBody");
                            ("value", str "Act");
                            ("purpose", str "tagging");
                          ] );
                    ];
                ] );
          ]),
      there,
      [ "mark:body-updated" ] );
    ( "yield:create",
      (fun s -> anew s "made-from-it" [ ("generatedFrom", of_reference s []) ]),
      (fun s -> in_the_new [ Resource s.id ]),
      [ "yield:created"; "mark:body-updated" ] );
    ("mark:delete", (fun s -> of_reference s []), there, [ "mark:removed" ]);
    ( "mark:update-entity-types",
      (fun s ->
        of_it s
          [
            ("currentEntityTypes", strs [ kind 0 ]);
            ("updatedEntityTypes", strs [ kind 1; kind 2 ]);
          ]),
      there,
      [
        "mark:entity-tag-added";
        "mark:entity-tag-added";
        "mark:entity-tag-removed";
      ] );
    ( "yield:update",
      (fun s -> of_it s (stored s "acted-on" "New bytes.\n")),
      there,
      [ "yield:updated" ] );
    ("mark:archive", (fun s -> of_it s []), there, [ "mark:archived" ]);
    ("mark:unarchive", (fun s -> of_it s []), there, [ "mark:unarchived" ]);
    ( "yield:clone-create",
      (fun s ->
        anew s "copy"
          [ ("token", str s.token); ("archiveOriginal", `Bool true) ]),
      (fun s -> in_the_new [ Resource s.copied ]),
      [ "yield:cloned"; "mark:archived" ] );
    ( "yield:clone-persist",
      (fun s -> anew s "another-copy" [ ("parentResourceId", str s.id) ]),
      (fun _ -> in_the_new []),
      [ "yield:cloned" ] );
    ( "frame:add-entity-type",
      (fun _ -> `Assoc [ ("tag", str "Acted") ]),
      in_the_vocabulary,
      [ "frame:entity-type-added" ] );
    ( "frame:add-tag-schema",
      (fun _ ->
        `Assoc
          [
            ( "schema",
              `Assoc
                [
                  ("id", str "acts");
                  ("name", str "Acts");
                  ("description", str "What was done");
                  ("domain", str "general");
                  ("tags", `List []);
                ] );
          ]),
      in_the_vocabulary,
      [ "frame:tag-schema-added" ] );
    ( "yield:add-turn",
      (fun s -> Conversations.turn s.conversation "q" s.id),
      in_the_conversation,
      [ "yield:turn-added" ] );
    ( "mark:name-conversation",
      (fun s -> Conversations.called s.conversation "Acts"),
      in_the_conversation,
      [ "mark:conversation-named" ] );
    ( "conversation:start-run",
      (fun s -> Conversing.start s.conversation "r"),
      in_the_conversation,
      [ "conversation:run-started" ] );
    ( "conversation:call-tools",
      (fun s ->
        Conversations.calls s.conversation "r" [ Conversations.call "k" ]),
      in_the_conversation,
      [ "conversation:tools-called" ] );
    ( "conversation:return-tool",
      (fun s -> Conversations.result s.conversation "r" "k"),
      in_the_conversation,
      [ "conversation:tool-returned" ] );
    ( "conversation:end-run",
      (fun s -> Conversations.finish s.conversation "r"),
      in_the_conversation,
      [ "conversation:run-ended" ] );
  ]

(* What a worker says of its mark job, which nothing answers. *)
let reports =
  [
    ("job:start", [], "job:started");
    ( "job:fail",
      [
        ("error", str "the model was unavailable");
        ("attempt", `Int 1);
        ("failureClass", str "transient");
        ("willRetry", `Bool true);
      ],
      "job:failed" );
    ( "job:complete",
      [
        ("attempt", `Int 2);
        ("result", `Assoc [ ("found", `Int 0); ("persisted", `Int 0) ]);
      ],
      "job:completed" );
  ]

(* Every command that says what it was sent with here, which harness-test holds
   to those that may. *)
let channels =
  List.map (fun (channel, _, _, _) -> channel) commands
  @ List.map (fun (channel, _, _) -> channel) reports

let recorded_on_each (w : A.t) =
  let ada = A.person w "ada" in
  let worker = A.worker w "acts" in
  let upload name stated =
    A.created w ada.did (fields name (uri name) @ stated) text
  in
  let id =
    upload "acted-on"
      [ ("entityTypes", Yojson.Safe.to_string (strs [ kind 0 ])) ]
  in
  let copied = upload "copied" [] in
  let token =
    A.string_member "token"
      (A.ask ada "yield:clone-token-requested" (on copied))
  in
  let reference =
    whole text id "thing" ~extra:[ ("motivation", str "linking") ]
  in
  ignore (A.ask ada "mark:commit" (commit id [ reference ]) : Yojson.Safe.t);
  let scene =
    { w; id; reference; copied; token; conversation = Fresh.uuid () }
  in
  (* Each says it was sent with a thing of its own name, so the events that
     say so are the events it appended. *)
  let appended channel (sender : A.client) streams types =
    let events =
      List.filter
        (Check.matches [ ("instrument", made_with channel) ])
        (List.concat_map (A.stored w) streams)
    in
    let what = "what " ^ channel ^ " appends" in
    Check.equal what (strs types) (types_of events);
    List.iter
      (fun event ->
        Check.equal (what ^ ": who sent it") (str sender.did)
          (Check.at event [ "userId" ]);
        said_once what event)
      events
  in
  List.iter
    (fun (channel, payload, streams, types) ->
      let said = said_with (made_with channel) (payload scene) in
      appended channel ada (streams scene (A.ask ada channel said)) types)
    commands;
  let job = [ ("jobId", str (Fresh.job_id ())); ("jobType", str "mark") ] in
  List.iter
    (fun (channel, members, type_) ->
      A.emit worker channel
        (said_with (made_with channel) (of_it scene (job @ members)));
      recorded w (Resource id) ("what " ^ channel ^ " appends") (of_type type_);
      appended channel worker [ Resource id ] [ type_ ])
    reports

(* ── Shown ────────────────────────────────────────────────────────── *)

let by_hand = made_with "A pencil"

let by_export =
  made_with "Sketches"
    ~settings:[ ("dpi", `Int 300); ("flattened", `Bool false) ]

let by_model = Instruments.allowed

let source uri =
  [ ("storageUri", uri); ("format", "text/plain"); ("rel", "source") ]

let shown_by_what_it_made (w : A.t) =
  let uri = "file://shown/drawn.md" in
  let id =
    A.recorded_id
      (A.upload w
         ~further:
           [
             (form_with by_export :: source "file://shown/exported.txt", "one");
             (source "file://shown/unsaid.txt", "two");
           ]
         (World.person_did w.world "ada")
         (form_with by_hand :: fields "Drawn" uri)
         text)
  in
  let events = A.stored w (Resource id) in
  Check.equal "the events"
    (strs
       [
         "yield:created";
         "yield:representation-added";
         "yield:representation-added";
       ])
    (types_of events);
  List.iter2
    (fun instrument event ->
      says "the event" instrument event;
      said_once "the event" event)
    [ Some by_hand; Some by_export; None ]
    events;
  Check.equal "the event's keys, in order"
    (strs
       [
         "type";
         "resourceId";
         "userId";
         "instrument";
         "version";
         "payload";
         "id";
         "timestamp";
         "metadata";
       ])
    (match List.hd events with
    | `Assoc members -> strs (List.map fst members)
    | other -> failwith (Check.shown other ^ " is not an object"));
  made_with_each w id "made" (Some by_hand)
    [ Some by_hand; Some by_export; None ];
  (* An annotation shows what it was made with, and goes on showing it when
     its body is changed with something else. *)
  let grace = A.person ~scopes:[ id ] w "grace" in
  let annotation_id =
    A.string_member "annotationId"
      (A.ask grace "mark:create-request"
         (said_with by_model
            (`Assoc
               [ ("resourceId", str id); ("request", highlight id "shows" 8) ])))
  in
  let annotation () =
    List.hd (Check.list (view w id) [ "annotations"; "annotations" ])
  in
  says "the annotation" (Some by_model) (annotation ());
  let _, fact = scoped_fact grace "the scoped fact" "mark:added" id in
  says "the fact" (Some by_model) fact.payload;
  says "the fact's annotation" (Some by_model)
    (Check.at fact.payload [ "annotation" ]);
  ignore
    (A.ask grace "bind:update-body"
       (said_with by_hand
          (`Assoc
             [
               ("resourceId", str id);
               ("annotationId", str annotation_id);
               ( "operations",
                 `List
                   [
                     `Assoc
                       [
                         ("op", str "add");
                         ( "item",
                           `Assoc
                             [
                               ("type", str "TextualBody");
                               ("value", str "Shown");
                               ("purpose", str "tagging");
                             ] );
                       ];
                   ] );
             ]))
      : Yojson.Safe.t);
  says "the annotation, its body changed" (Some by_model) (annotation ());
  (* Each reply that gives the events gives what each was done with. *)
  let named =
    `Assoc [ ("resourceId", str id); ("annotationId", str annotation_id) ]
  in
  List.iter
    (fun (channel, asked) ->
      let answered =
        List.filter
          (fun event ->
            of_type "mark:added" event || of_type "mark:body-updated" event)
          (Check.list (A.ask grace channel asked) [ "events" ])
      in
      Check.equal
        ("the events of " ^ channel)
        (strs [ "mark:added"; "mark:body-updated" ])
        (types_of answered);
      List.iter2
        (fun instrument event ->
          says ("an event of " ^ channel) (Some instrument) event)
        [ by_model; by_hand ] answered)
    [
      ("browse:annotation-history-requested", named);
      ("browse:events-requested", on id);
    ];
  (* New bytes are a new display, and the same resource. *)
  let update what bytes sent shown =
    A.write w uri bytes;
    ignore
      (A.ask grace "yield:update" (sent (new_content id uri bytes))
        : Yojson.Safe.t);
    made_with_each w id what (Some by_hand) [ shown; Some by_export; None ]
  in
  update "given new bytes" "drawn again\n" (said_with by_model) (Some by_model);
  update "given new bytes, and nothing said of them" "and again\n" Fun.id None;
  (* A reply shows it as the view does. *)
  says "the resource, browsed" (Some by_hand)
    (Check.at (A.ask grace "browse:resource-requested" (on id)) [ "resource" ]);
  says "the annotation, browsed" (Some by_model)
    (Check.at
       (A.ask grace "browse:annotation-requested"
          (`Assoc
             [ ("resourceId", str id); ("annotationId", str annotation_id) ]))
       [ "annotation" ]);
  let held = view w id in
  A.restart w;
  Check.equal "the view, built again from the log" held (view w id)

let shown_by_an_added_file (w : A.t) =
  let ada = World.person_did w.world "ada" in
  let id =
    A.created w ada (fields "Added to" "file://shown/added-to.md") text
  in
  let answered what stated bytes instrument =
    let reply = A.add w ada id stated bytes in
    Check.equal (what ^ ": its status") (`Int 200) (`Int reply.status);
    says what instrument (Check.at (json_of what reply) [ "representation" ])
  in
  let exported = source "file://shown/added.txt" in
  answered "a file added"
    (form_with by_export :: exported)
    "one" (Some by_export);
  answered "a file added, and nothing said of it"
    (source "file://shown/added-unsaid.txt")
    "two" None;
  List.iter2
    (fun instrument event ->
      says "the event" instrument event;
      said_once "the event" event)
    [ None; Some by_export; None ]
    (A.stored w (Resource id));
  made_with_each w id "added to" None [ None; Some by_export; None ];
  (* The file is held already, and is what it was. *)
  answered "the same file, said to be made otherwise"
    (form_with by_hand :: exported)
    "one" (Some by_export);
  Check.equal "the events" (`Int 3)
    (`Int (List.length (A.stored w (Resource id))));
  made_with_each w id "added to again" None [ None; Some by_export; None ]

(* ── Refused ──────────────────────────────────────────────────────── *)

(* What an upload's form may not say: what nobody may, as JSON, and what is no
   JSON. *)
let refused_forms () =
  ( {
      Instruments.why = "what is no JSON";
      said = str "gemma2:27b";
      setting = None;
    },
    "gemma2:27b" )
  :: List.map
       (fun (refused : Instruments.refused) ->
         (refused, Yojson.Safe.to_string refused.said))
       (Instruments.refused ())

let refused (w : A.t) =
  let ada = World.person_did w.world "ada" in
  let id = A.created w ada (fields "Held" "file://refused/held.md") text in
  let recorded () = strs (A.recorded_resources w) in
  let before = recorded () in
  let elsewhere = "file://refused/elsewhere.md"
  and beside = "file://refused/beside.txt" in
  let ways =
    [
      ( "an upload",
        fun said ->
          A.upload w ada
            (("instrument", said) :: fields "Elsewhere" elsewhere)
            text );
      ( "a further file of an upload",
        fun said ->
          A.upload w
            ~further:[ (("instrument", said) :: source beside, "one") ]
            ada
            (fields "Elsewhere" elsewhere)
            text );
      ( "a file added",
        fun said -> A.add w ada id (("instrument", said) :: source beside) "one"
      );
    ]
  in
  List.iter
    (fun (way, send) ->
      List.iter
        (fun ((refused : Instruments.refused), form) ->
          let what = Printf.sprintf "%s made with %s" way refused.why in
          let reply : Call.reply = send form in
          Check.equal (what ^ ": its status") (`Int 400) (`Int reply.status);
          let error = A.string_member "error" (json_of what reply) in
          Check.contains_text what "instrument" error;
          Instruments.holds_refusal what refused error)
        (refused_forms ()))
    ways;
  Check.equal "the resources recorded" before (recorded ());
  Check.equal "the resource's events" (strs [ "yield:created" ])
    (types_of (A.stored w (Resource id)));
  List.iter
    (fun uri ->
      Check.that
        ("nothing is stored at " ^ uri)
        (not (Sys.file_exists (A.content_path w uri))))
    [ elsewhere; beside ]

let tests implementations =
  with_archivist implementations "what an act was done with"
    [
      case
        "is recorded on each event a command appends, beside who sent it, for \
         every command that may say it"
        recorded_on_each;
      case
        "is shown by the resource, the representation and the annotation the \
         act made, whatever is done to them after"
        shown_by_what_it_made;
      case
        "is shown by a file added to a resource, and is not changed by adding \
         it again"
        shown_by_an_added_file;
      case ~timeout:120.0
        "is refused of an upload, naming the field and the setting and never \
         the setting's value, and nothing is stored or recorded"
        refused;
    ]
