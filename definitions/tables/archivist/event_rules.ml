open Xynolog_protocol_schema
open Xynolog_protocol
open Tables.Archivist_event_rules
(* ── What a rule reads ───────────────────────────────────────────────── *)

let term ?member ?its ?value ?as_ reads : rule_term =
  { reads; member; its; value; as_ }

let e ?its ?as_ member = term Event ~member ?its ?as_
let p ?its ?as_ member = term Payload ~member ?its ?as_
let id = term Id
let added = term Added
let word text = term Value ~value:(`String text)
let is value = term Value ~value

(* ── What it changes ─────────────────────────────────────────────────── *)

let change ?value ?by ?under member how : rule_change =
  { member; how; value; by; under }

let becomes member value = change member Becomes ~value
let keep_first member value = change member Keep_first ~value
let keep_last member value = change member Keep_last ~value
let remove ?by member value = change member Remove ~value ?by
let state set : rule_step = { within = None; set }
let within path set : rule_step = { within = Some path; set }
let in_ list ~each ?key ?where () : rule_within = { list; each; key; where }

let rule ?added ?when_ ?otherwise events steps : rules_item =
  { events; added; when_; steps; otherwise }

let nothing events = rule events []
let member_value (member, value) : rule_member = { member; value }
let made ?from with_ : added = { from; with_ = List.map member_value with_ }

let listed ?key ?in_dictionary_order list : lists_item =
  { list; key; in_dictionary_order }

(* ── A resource ──────────────────────────────────────────────────────── *)

let representations = "resource.representations"
let annotations = "annotations.annotations"

(* What a resource made and one copied have alike. *)
let begun of_its_own =
  state
    ([
       becomes "resource.name" (p "name");
       becomes "resource.entityTypes" (p "entityTypes" ~as_:Or_empty);
       becomes "resource.dateCreated" (e "timestamp");
       becomes "resource.wasAttributedTo" (p "wasAttributedTo");
       becomes "resource.generator" (p "generator");
       becomes "resource.instrument" (e "instrument");
     ]
    @ of_its_own
    @ [ change representations Append ~value:added ])

let display =
  made
    [
      ("mediaType", p "format");
      ("checksum", p "contentChecksum");
      ("byteSize", p "contentByteSize");
      ("rel", word "display");
      ("language", p "language");
      ("storageUri", p "storageUri");
      ("instrument", e "instrument");
    ]

let modified = state [ becomes "resource.dateModified" (e "timestamp") ]

let at_the_place list ~each =
  within
    [
      in_ list ~each
        ~where:{ member = "storageUri"; is = p "fromUri"; as_place = Some () }
        ();
    ]
    [ becomes "storageUri" (p "toUri") ]

let of_a_resource =
  [
    rule [ "yield:created" ] ~added:display
      [
        begun
          [
            becomes "resource.isDraft" (p "isDraft");
            becomes "resource.wasDerivedFrom"
              (p "generatedFrom" ~its:"resourceId");
            becomes "resource.originatedFrom" (p "originatedFrom");
            becomes "resource.madeAs" (p "madeAs");
          ];
      ];
    rule [ "yield:cloned" ] ~added:display
      [ begun [ becomes "resource.sourceResourceId" (p "parentResourceId") ] ];
    rule [ "yield:updated" ]
      [
        within
          [
            in_ representations ~each:"file"
              ~where:{ member = "rel"; is = word "display"; as_place = None }
              ();
          ]
          [
            becomes "checksum" (p "contentChecksum");
            becomes "byteSize" (p "contentByteSize");
            becomes "instrument" (e "instrument");
          ];
        modified;
      ];
    rule [ "yield:moved" ]
      [
        at_the_place representations ~each:"file";
        at_the_place "texts" ~each:"text";
        modified;
      ];
    rule
      [ "yield:representation-added" ]
      ~added:
        (made ~from:"representation"
           [
             ("instrument", e "instrument");
             ("created", e "timestamp");
             ("generator", e "userId" ~as_:Agent);
           ])
      ~when_:{ member = "rel"; is = "anchored-text" }
      [ state [ keep_last "texts" added ] ]
      ~otherwise:[ state [ keep_first representations added ] ];
    rule
      [ "yield:representation-removed" ]
      [
        state
          [
            remove representations (p "checksum");
            remove "texts" (p "checksum") ~by:"checksum";
          ];
      ];
    rule [ "mark:added" ]
      ~added:
        (made ~from:"annotation"
           [
             ("instrument", e "instrument");
             ("body", p "annotation.body" ~as_:Or_none);
           ])
      [ state [ keep_first annotations added ] ];
    rule [ "mark:removed" ] [ state [ remove annotations (p "annotationId") ] ];
    rule [ "mark:body-updated" ]
      [
        within
          [ in_ annotations ~each:"annotation" ~key:(p "annotationId") () ]
          [
            change "body" Edit ~value:(p "operations");
            becomes "modified" (e "timestamp");
          ];
      ];
    rule
      [ "mark:entity-tag-added" ]
      [ state [ keep_first "resource.entityTypes" (p "entityType") ] ];
    rule
      [ "mark:entity-tag-removed" ]
      [ state [ remove "resource.entityTypes" (p "entityType") ] ];
    rule [ "mark:archived" ]
      [ state [ becomes "resource.archived" (is (`Bool true)) ] ];
    rule [ "mark:unarchived" ]
      [ state [ becomes "resource.archived" (is (`Bool false)) ] ];
    nothing
      [
        "job:assigned";
        "job:cancel-accepted";
        "job:released";
        "job:completed";
        "job:failed";
        "job:cancelled";
      ];
  ]

let resource : functions_item =
  {
    name = "changeResource";
    stream = Resource;
    state = "View";
    variable = "v";
    log = "resourceState";
    begins =
      List.map member_value
        [
          ("resource.@context", word "https://schema.org/");
          ("resource.@id", id);
          ("resource.name", word "");
          (representations, is (`List []));
          ("resource.archived", is (`Bool false));
          ("resource.entityTypes", is (`List []));
          ("annotations.resourceId", id);
          (annotations, is (`List []));
          ("annotations.version", is (`Int 0));
          ("annotations.updatedAt", word "");
          ("texts", is (`List []));
        ];
    lists =
      [
        listed representations ~key:"checksum";
        listed "texts" ~key:"contentChecksum";
        listed annotations ~key:"id";
        listed "resource.entityTypes";
      ];
    every =
      [
        state
          [
            change "annotations.version" Counted;
            becomes "annotations.updatedAt" (e "timestamp");
            becomes "lastSequence" (e "metadata.sequenceNumber");
          ];
      ];
    shows_text = Some ();
    rules = of_a_resource;
  }

(* ── The vocabulary, and what principals are called ──────────────────── *)

let vocabulary : functions_item =
  {
    name = "changeVocabulary";
    stream = Vocabulary;
    state = "Vocabulary";
    variable = "k";
    log = "vocabularyState";
    begins =
      List.map member_value
        [ ("entityTypes", is (`List [])); ("tagSchemas", is (`List [])) ];
    lists =
      [
        listed "entityTypes" ~in_dictionary_order:();
        listed "tagSchemas" ~key:"id" ~in_dictionary_order:();
      ];
    every = [];
    shows_text = None;
    rules =
      [
        rule
          [ "frame:entity-type-added" ]
          [ state [ keep_first "entityTypes" (p "entityType") ] ];
        rule
          [ "frame:tag-schema-added" ]
          [ state [ keep_last "tagSchemas" (p "schema") ] ];
      ];
  }

let principal : functions_item =
  {
    name = "changeProfiles";
    stream = Principal;
    state = "Profiles";
    variable = "k";
    log = "profilesState";
    begins = [ member_value ("profiles", is (`Assoc [])) ];
    lists = [];
    every = [];
    shows_text = None;
    rules =
      [
        rule [ "principal:profiled" ]
          ~added:(made [ ("name", p "name"); ("since", e "timestamp") ])
          [
            state [ change "profiles" Insert ~under:(e "userId") ~value:added ];
          ];
      ];
  }

(* ── A conversation ──────────────────────────────────────────────────── *)

(* What a conversation's things say of their event. *)
let recorded_as moment =
  [
    ("by", e "userId" ~as_:Agent);
    ("instrument", e "instrument");
    (moment, e "timestamp");
  ]

let of_payload = List.map (fun member -> (member, p member))
let its_run = in_ "runs" ~each:"run" ~key:(p "runId") ()

let conversation : functions_item =
  {
    name = "changeConversation";
    stream = Conversation;
    state = "Conversation";
    variable = "c";
    log = "conversationState";
    begins =
      List.map member_value
        [
          ("conversationId", id);
          ("turns", is (`List []));
          ("runs", is (`List []));
        ];
    lists =
      [
        listed "turns" ~key:"turnId";
        listed "runs" ~key:"runId";
        listed "runs.steps.calls" ~key:"callId";
      ];
    every = [];
    shows_text = None;
    rules =
      [
        rule [ "yield:turn-added" ]
          ~added:
            (made
               (of_payload [ "turnId"; "priorTurnId"; "message"; "runId" ]
               @ recorded_as "added"))
          [
            state [ keep_first "turns" added ];
            within [ its_run ]
              [
                becomes "state" (word "answered");
                becomes "ended" (e "timestamp");
              ];
          ];
        rule
          [ "mark:conversation-named" ]
          [ state [ becomes "name" (p "name") ] ];
        rule
          [ "conversation:run-started" ]
          ~added:
            (made
               (of_payload
                  [
                    "runId";
                    "answersTurnId";
                    "given";
                    "shownFromTurnId";
                    "callsShownFromTurnId";
                  ]
               @ recorded_as "started"
               @ [ ("state", word "open"); ("steps", is (`List [])) ]))
          [ state [ keep_first "runs" added ] ];
        rule
          [ "conversation:tools-called" ]
          ~added:(made (of_payload [ "said"; "calls" ] @ recorded_as "called"))
          [ within [ its_run ] [ change "steps" Append ~value:added ] ];
        rule
          [ "conversation:tool-returned" ]
          ~added:
            (made (of_payload [ "outcome"; "told" ] @ recorded_as "returned"))
          [
            within
              [
                its_run;
                in_ "steps" ~each:"step" ();
                in_ "calls" ~each:"call" ~key:(p "callId") ();
              ]
              [ becomes "result" added ];
          ];
        rule
          [ "conversation:run-ended" ]
          [
            within [ its_run ]
              [
                becomes "state" (p "outcome");
                becomes "ended" (e "timestamp");
                becomes "reason" (p "reason");
              ];
          ];
      ];
  }

let does (written, does) : operations_item = { written; does }
let means (written, means) : words_item = { written; means }

let v =
  Author.table "archivist" "event-rules" ~stamp
    {
      comment =
        "What each event of the record changes (ARCHIVIST.md § What each event \
         changes). There is a function for each kind of stream: it takes a \
         state and the next event of the stream, and is the state after it. A \
         stream's events are given to it in the order of their sequence \
         numbers, from the state it `begins` with. A resource's state is its \
         ResourceView, and beside it `texts`: the anchored text of each \
         content the resource has had, which no file holds. The vocabulary's \
         is its EntityTypesProjection and its TagSchemasProjection in one, and \
         every principal's stream adds to one ProfilesProjection. A \
         conversation's is its Conversation but for its `title`, with each \
         run's `steps`, as its ConversationRunDetail has them, within the run. \
         ARCHIVIST.md shows each function in Lean's notation, as it is printed \
         from here, and the compiler refuses a page that shows it otherwise.";
      functions = [ resource; vocabulary; principal; conversation ];
      operations =
        List.map does
          [
            ( "l.keepFirst a",
              "`l` with `a` at its end. `l` as it is, where a thing in it has \
               `a`'s key, or where `a` has no key." );
            ( "l.keepLast a",
              "`l` with `a` in place of the thing that has `a`'s key, or at \
               its end where none has. `l` as it is, where `a` has no key." );
            ("l ++ [a]", "`l` with `a` at its end.");
            ( "l.remove k",
              "`l` without what has the key `k`. `l` as it is, where `k` is \
               absent." );
            ( "l.removeWhere (·.m = x)",
              "`l` without what has `x` as its `m`. `l` as it is, where `x` is \
               absent." );
            ( "l.change k fun a => b",
              "`l` with `b` in place of `a`, the thing that has the key `k`. \
               `l` as it is, where none has or `k` is absent." );
            ( "l.changeWhere (·.m = x) fun a => b",
              "The same of each thing that has `x` as its `m`. `l` as it is, \
               where none has or `x` is absent." );
            ("l.map fun a => b", "The same of each thing in `l`.");
            ( "l.insert k a",
              "`l`, which is by key, with `a` under `k`, in place of what was \
               there." );
          ];
      words =
        List.map means
          [
            ( "agent d",
              "The agent the DID `d` stands for: software or a person, as \
               definitions/tables/principals/kind_cases.ml reads it, with `d` \
               as its `@id` and nothing else." );
            ( "place u",
              "The one place in the working tree that the storage URI `u` is \
               of, however it spells it: its path, with no empty or `.` part."
            );
            ("orEmpty x", "`x`, or an empty list where it is absent.");
            ("orNone x", "`x`, or nothing where it is an empty list.");
            ( "edit b ops",
              "The body `b` after each of `ops`, in order. An absent body is \
               read as an empty list, and one that is no list as a list of it. \
               `add` does nothing where an item is the same as its own. \
               Otherwise it puts its item in the place of the \
               `SpecificResource` the body holds, where its own is one too, \
               and at the end where not. `remove` takes out the first item \
               that is the same as its own. `replace` puts `newItem` in the \
               place of the first that is the same as `oldItem`. An item is \
               the same as another when it has that one's `type`; its \
               `source`, of a `SpecificResource`, or its `value`, of any \
               other; and its `purpose`, where that one names one." );
            ( "showText v",
              "`v`, whose representations hold one anchored text and no other: \
               the one of `v.texts` whose `contentChecksum` is the `checksum` \
               of the display. None, where there is no such text or no \
               display." );
          ];
    }
