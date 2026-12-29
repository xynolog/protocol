open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Archivist_event_rule_cases
module E = Example_cases

let str = E.str
let strs = E.strs
let ada = E.ada
let bea = E.bea

(* ── Events ──────────────────────────────────────────────────────────── *)

(* What somebody did, before it has a place in a stream. *)
type act = {
  type_ : string;
  by : string;
  made_with : Yojson.Safe.t option;
  payload : (string * Yojson.Safe.t) list;
}

let act ?(by = ada) ?made_with type_ payload = { type_; by; made_with; payload }

type stream =
  | Of_resource of string
  | Of_the_vocabulary
  | Of_conversation of string

let optional name =
  Option.fold ~none:[] ~some:(fun value : (string * Yojson.Safe.t) list ->
      [ (name, value) ])

(* The event of [stream] that records [act]: number [sequence], at the moment of
   that number, so a state says of a moment which event it is of. *)
let recorded ~case stream sequence { type_; by; made_with; payload } :
    Yojson.Safe.t =
  let of_resource, payload =
    match stream with
    | Of_resource id -> ([ ("resourceId", str id) ], payload)
    | Of_the_vocabulary -> ([], payload)
    | Of_conversation id -> ([], ("conversationId", str id) :: payload)
  in
  `Assoc
    ([
       ( "id",
         str
           (Printf.sprintf "00000000-0000-4000-8000-%012d"
              ((case * 1000) + sequence)) );
       ("type", str type_);
       ("timestamp", E.at sequence);
       ("userId", str by);
     ]
    @ optional "instrument" made_with
    @ of_resource
    @ [
        ("version", `Int 1);
        ("payload", `Assoc payload);
        ("metadata", `Assoc [ ("sequenceNumber", `Int sequence) ]);
      ])

(* The case number [case]: [acts] recorded in [stream], and what they come to. *)
let case stream why acts comes_to case =
  {
    why;
    events = List.mapi (fun i act -> recorded ~case stream (i + 1) act) acts;
    comes_to;
  }

(* ── A resource's ────────────────────────────────────────────────────── *)

(* A content is known here by a letter, and there is no file of it: its checksum
   is that letter over and over. *)
let checksum letter = str (String.make 64 letter)
let size letter : Yojson.Safe.t = `Int (Char.code letter)
let place path = str ("file://" ^ path)

let making ?made_with ?(more = []) type_ name letter path =
  act ?made_with type_
    ([
       ("name", str name);
       ("format", str "text/markdown");
       ("contentChecksum", checksum letter);
       ("contentByteSize", size letter);
       ("storageUri", place path);
     ]
    @ more @ E.made_by ada)

let created ?more name letter path =
  making ?more "yield:created" name letter path

let updated ?made_with letter =
  act ?made_with "yield:updated"
    [ ("contentChecksum", checksum letter); ("contentByteSize", size letter) ]

let moved from_ to_ =
  act "yield:moved" [ ("fromUri", str from_); ("toUri", place to_) ]

(* A file beside a resource's display. *)
let source letter path =
  [
    ("mediaType", str "text/plain");
    ("checksum", checksum letter);
    ("byteSize", size letter);
    ("rel", str "source");
    ("storageUri", place path);
  ]

(* An anchored text, read from the content [of_]. *)
let text ~of_ letter path =
  [
    ("mediaType", str Definitions_schemas.Page_anchored_text.media_type);
    ("checksum", checksum letter);
    ("byteSize", size letter);
    ("rel", str "anchored-text");
    ("contentChecksum", checksum of_);
    ("storageUri", place path);
  ]

(* [file], which has no bytes stored. *)
let nowhere = List.remove_assoc "storageUri"

let added ?by ?made_with file =
  act ?by ?made_with "yield:representation-added"
    [ ("representation", `Assoc file) ]

(* [file] as a view shows it, added by the event number [n]. *)
let shown ?(by = ada) ?made_with n file : Yojson.Safe.t =
  `Assoc
    (file
    @ optional "instrument" made_with
    @ [ ("created", E.at n); ("generator", E.as_agent by) ])

let display ?made_with letter path : Yojson.Safe.t =
  `Assoc
    ([
       ("mediaType", str "text/markdown");
       ("checksum", checksum letter);
       ("byteSize", size letter);
       ("rel", str "display");
       ("storageUri", place path);
     ]
    @ optional "instrument" made_with)

(* A resource whose events, [acts], come to a view with these. *)
let resource ?(annotations = []) id why acts descriptor =
  let last = List.length acts in
  case (Of_resource id) why acts
    (View
       {
         view =
           `Assoc
             [
               ( "resource",
                 `Assoc
                   (("@context", str "https://schema.org/")
                   :: ("@id", str id)
                   :: descriptor) );
               ( "annotations",
                 `Assoc
                   [
                     ("resourceId", str id);
                     ("annotations", `List annotations);
                     ("version", `Int last);
                     ("updatedAt", E.at last);
                   ] );
               ("lastSequence", `Int last);
             ];
       })

(* What a view says of a resource that Ada made, by its first event. *)
let made_by_ada ?(entity_types = []) ?modified name files more =
  [
    ("name", str name);
    ("entityTypes", strs entity_types);
    ("archived", `Bool false);
    ("dateCreated", E.at 1);
    ("representations", `List files);
  ]
  @ optional "dateModified" (Option.map E.at modified)
  @ more
  @ List.remove_assoc "creator" (E.made_by ada)

(* The resource that is the first message of every conversation below. *)
let question = "question"
let what_is_asked = "What is a kestrel?"

let of_its_making =
  [
    resource "no-beginning"
      "a stream that does not begin with the making of a resource comes to a \
       view all the same, with no name, no file and no entity type"
      [ act "mark:archived" [] ]
      [
        ("name", str "");
        ("entityTypes", `List []);
        ("archived", `Bool true);
        ("representations", `List []);
      ];
    resource "from-another"
      "a resource made with no entity types has an empty list of them, and \
       says what it was made from and where it came from"
      [
        created "Of the harbour" 'a' "made/harbour.md"
          ~more:
            [
              ( "generatedFrom",
                `Assoc
                  [
                    ("resourceId", str question);
                    ("annotationId", str "the-harbour");
                  ] );
              ( "originatedFrom",
                `Assoc
                  [
                    ("address", str "https://example.org/harbour");
                    ("learned", str "given");
                  ] );
            ];
      ]
      (made_by_ada "Of the harbour"
         [ display 'a' "made/harbour.md" ]
         [
           ("wasDerivedFrom", str question);
           ( "originatedFrom",
             `Assoc
               [
                 ("address", str "https://example.org/harbour");
                 ("learned", str "given");
               ] );
         ]);
    resource "copied"
      "a copy made with no entity types has an empty list of them, and it and \
       its file say what it was made with"
      [
        making "yield:cloned" "Of the harbour, again" 'a' "made/harbour-2.md"
          ~made_with:E.pencil
          ~more:[ ("parentResourceId", str "from-another") ];
      ]
      (made_by_ada "Of the harbour, again"
         [ display 'a' "made/harbour-2.md" ~made_with:E.pencil ]
         [ ("sourceResourceId", str "from-another"); ("instrument", E.pencil) ]);
    resource question "an entity type added twice is there once"
      [
        created what_is_asked 'a' "asked/kestrel.md";
        act "mark:entity-tag-added" [ ("entityType", str "Concept") ];
        act "mark:entity-tag-added" [ ("entityType", str "Event") ];
        act "mark:entity-tag-added" [ ("entityType", str "Concept") ];
      ]
      (made_by_ada what_is_asked ~entity_types:[ "Concept"; "Event" ]
         [ display 'a' "asked/kestrel.md" ]
         []);
  ]

(* A resource that has had two contents, each with a text, and whose first text
   has moved: its files are in [folder]. *)
let first_text = text ~of_:'a' 'c'
let second_text = text ~of_:'d' 'e'

let two_texts folder =
  [
    created "Boats" 'a' (folder ^ "/boats.md");
    added (first_text (folder ^ "/first.json"));
    updated 'd';
    added (second_text (folder ^ "/second.json"));
    moved
      (Printf.sprintf "file:///%s/./first.json" folder)
      (folder ^ "/first-moved.json");
  ]

let of_its_files =
  [
    resource "updated"
      "new content is the display's alone: a file beside it stays as it was"
      [
        created "Tides" 'a' "tides/tides.md";
        added (source 'b' "tides/tides.txt") ~by:bea ~made_with:E.pencil;
        updated 'c' ~made_with:E.model;
      ]
      (made_by_ada "Tides" ~modified:3
         [
           display 'c' "tides/tides.md" ~made_with:E.model;
           shown 2 (source 'b' "tides/tides.txt") ~by:bea ~made_with:E.pencil;
         ]
         []);
    resource "moved"
      "a move is of the file at one place, however the place is spelled: a \
       file beside it stays where it was"
      [
        created "Winds" 'a' "winds/winds.md";
        added (source 'b' "winds/winds.txt");
        moved "file:///winds//./winds.md" "winds/winds-moved.md";
      ]
      (made_by_ada "Winds" ~modified:3
         [
           display 'a' "winds/winds-moved.md";
           shown 2 (source 'b' "winds/winds.txt");
         ]
         []);
    resource "moved-from-no-place"
      "a move from what is no place in the working tree is of no file, and not \
       of one that has none"
      [
        created "Fogs" 'a' "fogs/fogs.md";
        added (nowhere (source 'b' "fogs/fogs.txt"));
        added (nowhere (text ~of_:'a' 'c' "fogs/fogs.json"));
        moved "https://example.org/fogs.txt" "fogs/fogs-moved.txt";
      ]
      (made_by_ada "Fogs" ~modified:4
         [
           display 'a' "fogs/fogs.md";
           shown 2 (nowhere (source 'b' "fogs/fogs.txt"));
           shown 3 (nowhere (text ~of_:'a' 'c' "fogs/fogs.json"));
         ]
         []);
    resource "text-of-before"
      "a text of a content the resource no longer has moves too, and is where \
       it was moved to when that content comes back"
      (two_texts "boats" @ [ updated 'a' ])
      (made_by_ada "Boats" ~modified:6
         [
           display 'a' "boats/boats.md";
           shown 2 (first_text "boats/first-moved.json");
         ]
         []);
    resource "text-beside"
      "where such a text moves, the text of the content the resource has stays \
       where it was"
      (two_texts "ships")
      (made_by_ada "Boats" ~modified:5
         [
           display 'd' "ships/boats.md";
           shown 4 (second_text "ships/second.json");
         ]
         []);
    resource "text-again"
      "a second text of one content takes the place of the first"
      [
        created "Nets" 'a' "nets/nets.md";
        added (first_text "nets/nets.json") ~made_with:E.extractor;
        added (text ~of_:'a' 'd' "nets/nets.json") ~by:E.reader;
      ]
      (made_by_ada "Nets"
         [
           display 'a' "nets/nets.md";
           shown 3 (text ~of_:'a' 'd' "nets/nets.json") ~by:E.reader;
         ]
         []);
    resource "text-removed" "a text that is removed is shown no longer"
      [
        created "Ropes" 'a' "ropes/ropes.md";
        added (first_text "ropes/ropes.json");
        act "yield:representation-removed" [ ("checksum", checksum 'c') ];
      ]
      (made_by_ada "Ropes" [ display 'a' "ropes/ropes.md" ] []);
    resource "same-bytes"
      "a file with the bytes of one the resource has already is not added: \
       here it has the display's"
      [
        created "Sails" 'a' "sails/sails.md";
        added (source 'a' "sails/sails.txt");
      ]
      (made_by_ada "Sails" [ display 'a' "sails/sails.md" ] []);
  ]

(* ── Its annotations ─────────────────────────────────────────────────── *)

(* The annotation [on]-1, of the whole of the resource [on], made by Ada as the
   event number [n]. *)
let annotation ?body ?(more = []) ~n on motivation : Yojson.Safe.t =
  `Assoc
    ([
       ("@context", str "http://www.w3.org/ns/anno.jsonld");
       ("type", str "Annotation");
       ("id", str (on ^ "-1"));
       ("motivation", str motivation);
       ("target", str on);
     ]
    @ optional "body" body
    @ [ ("created", E.at n) ]
    @ E.made_by ada @ more)

let annotated ?body ~n on motivation =
  act "mark:added" [ ("annotation", annotation ?body ~n on motivation) ]

let words ?purpose value : Yojson.Safe.t =
  `Assoc
    ([ ("type", str "TextualBody"); ("value", str value) ]
    @ optional "purpose" (Option.map str purpose))

let link source : Yojson.Safe.t =
  `Assoc
    [
      ("type", str "SpecificResource");
      ("source", str source);
      ("purpose", str "linking");
    ]

let add item : Yojson.Safe.t = `Assoc [ ("op", str "add"); ("item", item) ]

let remove item : Yojson.Safe.t =
  `Assoc [ ("op", str "remove"); ("item", item) ]

let replace old_item new_item : Yojson.Safe.t =
  `Assoc [ ("op", str "replace"); ("oldItem", old_item); ("newItem", new_item) ]

(* A resource with one annotation, whose [body] these [operations] make
   [becomes]: nothing, where it is absent. *)
let edited id why ?body operations ?becomes () =
  let at = id ^ "/page.md" in
  resource id why
    [
      created "A page" 'a' at;
      annotated ?body ~n:2 id "linking";
      act "mark:body-updated"
        [ ("annotationId", str (id ^ "-1")); ("operations", `List operations) ];
    ]
    (made_by_ada "A page" [ display 'a' at ] [])
    ~annotations:
      [
        annotation ~n:2 id "linking"
          ?body:(Option.map (fun items : Yojson.Safe.t -> `List items) becomes)
          ~more:[ ("modified", E.at 3) ];
      ]

let person = words "Person" ~purpose:"tagging"
let list items : Yojson.Safe.t = `List items

let of_its_annotations =
  [
    resource "annotated-again"
      "an annotation added again under an id that is held changes nothing"
      [
        created "Gulls" 'a' "gulls/gulls.md";
        annotated ~n:2 "annotated-again" "highlighting";
        annotated ~n:3 "annotated-again" "commenting"
          ~body:(list [ words "Loud." ~purpose:"commenting" ]);
      ]
      (made_by_ada "Gulls" [ display 'a' "gulls/gulls.md" ] [])
      ~annotations:[ annotation ~n:2 "annotated-again" "highlighting" ];
    edited "body-begun" "an item is added to an annotation that has no body"
      [ add person ]
      ~becomes:[ person ] ();
    edited "body-no-list"
      "a body that is no list is read as a list of the one it is" ~body:person
      [ add (link question) ]
      ~becomes:[ person; link question ]
      ();
    edited "body-same"
      "an item is not added where the body has the same one, and where it says \
       no purpose, one of any purpose is the same"
      ~body:(list [ person ])
      [ add person; add (words "Person") ]
      ~becomes:[ person ] ();
    edited "body-one-link"
      "a link takes the place of the link the body has, where that one was"
      ~body:(list [ link "copied"; person ])
      [ add (link question) ]
      ~becomes:[ link question; person ]
      ();
    edited "body-less"
      "an item is removed by its words and its purpose; where the one asked \
       for says no purpose, the first with its words is; and nothing is where \
       the body has none that is the same"
      ~body:
        (list
           [
             words "Person" ~purpose:"commenting";
             person;
             link "copied";
             words "Place" ~purpose:"tagging";
             words "Place" ~purpose:"commenting";
           ])
      [ remove person; remove (words "Place"); remove (link question) ]
      ~becomes:
        [
          words "Person" ~purpose:"commenting";
          link "copied";
          words "Place" ~purpose:"commenting";
        ]
      ();
    edited "body-none" "an annotation whose last item is removed has no body"
      ~body:(list [ person ])
      [ remove person ]
      ();
    edited "body-replaced"
      "an item is replaced where it was, and one that the body has not is not \
       replaced"
      ~body:(list [ person; link "copied" ])
      [
        replace person (words "Bird" ~purpose:"tagging");
        replace person (words "Fish" ~purpose:"tagging");
      ]
      ~becomes:[ words "Bird" ~purpose:"tagging"; link "copied" ]
      ();
  ]

(* ── The vocabulary's ────────────────────────────────────────────────── *)

let type_added ?by type_ =
  act ?by "frame:entity-type-added" [ ("entityType", str type_) ]

(* What every Archivist adds, if nobody has. *)
let seeded = List.map (type_added ~by:E.itself) Default_entity_types.seeded

let tag_schema id name =
  E.with_members [ ("id", str id); ("name", str name) ] E.parts_of_a_letter

let schema_added schema = act "frame:tag-schema-added" [ ("schema", schema) ]

let vocabulary why acts ~entity_types ~tag_schemas =
  case Of_the_vocabulary why (seeded @ acts)
    (Vocabulary
       {
         entity_types = `Assoc [ ("entityTypes", strs entity_types) ];
         tag_schemas = `Assoc [ ("tagSchemas", `List tag_schemas) ];
       })

let of_the_vocabulary =
  [
    vocabulary
      "a vocabulary with no tag schema has an empty list of them, and its \
       entity types are in the order of a dictionary, whatever order they were \
       added in"
      [ type_added "Boat" ]
      ~entity_types:
        [
          "Author";
          "Boat";
          "Concept";
          "Date";
          "Event";
          "Location";
          "Organization";
          "Person";
          "Product";
          "Technology";
        ]
      ~tag_schemas:[];
    vocabulary
      "an entity type added again is there once, and one that differs from it \
       in its case alone is another, the small letter first; a tag schema \
       added again under its id takes the place of the first; and the schemas \
       are in the order of their ids"
      [
        type_added "Letter";
        type_added "letter";
        type_added "Letter";
        schema_added (tag_schema "letters" "Letters");
        schema_added (tag_schema "boats" "Boats");
        schema_added (tag_schema "letters" "The parts of a letter");
      ]
      ~entity_types:
        [
          "Author";
          "Concept";
          "Date";
          "Event";
          "letter";
          "Letter";
          "Location";
          "Organization";
          "Person";
          "Product";
          "Technology";
        ]
      ~tag_schemas:
        [
          tag_schema "boats" "Boats";
          tag_schema "letters" "The parts of a letter";
        ];
  ]

(* ── A conversation's ────────────────────────────────────────────────── *)

let message : Yojson.Safe.t =
  `Assoc [ ("resourceId", str question); ("contentChecksum", checksum 'a') ]

let turn_members ?after ?run id =
  [ ("turnId", str id) ]
  @ optional "priorTurnId" (Option.map str after)
  @ [ ("message", message) ]
  @ optional "runId" (Option.map str run)

let turn ?made_with ?after ?run id =
  act ?made_with "yield:turn-added" (turn_members ?after ?run id)

let run_members ?calls_from ~answers id =
  [
    ("runId", str id);
    ("answersTurnId", str answers);
    ("given", `List []);
    ("shownFromTurnId", str answers);
  ]
  @ optional "callsShownFromTurnId" (Option.map str calls_from)

let run ?made_with ?calls_from ~answers id =
  act ?made_with "conversation:run-started"
    (run_members ?calls_from ~answers id)

let call id =
  [
    ("callId", str id);
    ("tool", str "browse_resource");
    ("arguments", `Assoc [ ("resourceId", str question) ]);
  ]

let called run calls =
  act "conversation:tools-called"
    [
      ("runId", str run);
      ("calls", `List (List.map (fun id -> `Assoc (call id)) calls));
    ]

let result = [ ("outcome", str "returned"); ("told", str "A small falcon.") ]

let returned ?made_with run call =
  act ?made_with "conversation:tool-returned"
    ([ ("runId", str run); ("callId", str call) ] @ result)

let ended ?reason run outcome =
  act "conversation:run-ended"
    ([ ("runId", str run); ("outcome", str outcome) ]
    @ optional "reason" (Option.map str reason))

let by_ada = ("by", E.as_agent ada)

(* A turn that Ada added as the event number [n], as an answer has it. *)
let a_turn ?after ?run n id : Yojson.Safe.t =
  `Assoc (turn_members ?after ?run id @ [ by_ada; ("added", E.at n) ])

(* A run that Ada started as the event number [n]. *)
let a_run ?calls_from ~answers n id state more : Yojson.Safe.t =
  `Assoc
    (run_members ?calls_from ~answers id
    @ [ by_ada; ("started", E.at n); ("state", str state) ]
    @ more)

(* The calls of the event number [n], each with what became of it. *)
let a_step n calls : Yojson.Safe.t =
  `Assoc [ ("calls", `List calls); by_ada; ("called", E.at n) ]

let a_call ?result id : Yojson.Safe.t =
  `Assoc (call id @ optional "result" result)

(* A conversation whose events, [acts], come to these [turns], and to each of
   [runs] with its steps. *)
let conversation id why acts turns runs =
  case (Of_conversation id) why acts
    (Conversation
       {
         conversation =
           `Assoc
             [
               ("conversationId", str id);
               ("title", str what_is_asked);
               ("turns", `List turns);
               ("runs", `List (List.map fst runs));
             ];
         runs =
           List.map
             (fun (run, steps) : Yojson.Safe.t ->
               `Assoc
                 [
                   ("conversationId", str id);
                   ("run", run);
                   ("steps", `List steps);
                 ])
             runs;
       })

let of_a_conversation =
  [
    conversation "one-turn"
      "a conversation nobody has run a model over has an empty list of runs, \
       and one that was given no name is called what its first message is"
      [ turn "q" ]
      [ a_turn 1 "q" ]
      [];
    conversation "side-by-side"
      "what is recorded of one run changes no other: here each has a call of \
       one id, and one of them is answered while the other is open"
      [
        turn "q";
        run "r-1" ~answers:"q";
        run "r-2" ~answers:"q" ~calls_from:"q";
        called "r-1" [ "c-1"; "c-2" ];
        called "r-2" [ "c-1" ];
        returned "r-1" "c-1" ~made_with:E.extractor;
        turn "a" ~after:"q" ~run:"r-1";
      ]
      [ a_turn 1 "q"; a_turn 7 "a" ~after:"q" ~run:"r-1" ]
      [
        ( a_run 2 "r-1" ~answers:"q" "answered" [ ("ended", E.at 7) ],
          [
            a_step 4
              [
                a_call "c-1"
                  ~result:
                    (`Assoc
                       (result
                       @ [
                           by_ada;
                           ("instrument", E.extractor);
                           ("returned", E.at 6);
                         ]));
                a_call "c-2";
              ];
          ] );
        ( a_run 3 "r-2" ~answers:"q" ~calls_from:"q" "open" [],
          [ a_step 5 [ a_call "c-1" ] ] );
      ];
    conversation "failed" "a run that failed says why"
      [
        turn "q";
        run "r" ~answers:"q";
        ended "r" "failed" ~reason:"the model was unavailable";
      ]
      [ a_turn 1 "q" ]
      [
        ( a_run 2 "r" ~answers:"q" "failed"
            [ ("ended", E.at 3); ("reason", str "the model was unavailable") ],
          [] );
      ];
  ]

(* A conversation whose last event does not fit those before it: a turn, [acts],
   and then [last]. *)
let misfit id why acts last =
  case (Of_conversation id) why ((turn "q" :: acts) @ [ last ]) Misfit

let started = run "r" ~answers:"q"
let stopped = ended "r" "stopped"

let that_do_not_fit =
  [
    misfit "turn-again" "a turn does not fit under the id of another" []
      (turn "q");
    misfit "turn-after-none"
      "a turn does not fit after one that the conversation has not" []
      (turn "a" ~after:"x");
    misfit "turn-of-no-run"
      "a turn does not fit as the answer of a run that the conversation has not"
      []
      (turn "a" ~after:"q" ~run:"r");
    misfit "turn-of-a-run-over"
      "a turn does not fit as the answer of a run that is over"
      [ started; stopped ]
      (turn "a" ~after:"q" ~run:"r");
    misfit "run-again" "a run does not fit under the id of another"
      [ started; stopped ] started;
    misfit "run-of-no-turn"
      "a run does not fit where the conversation has not the turn it answers" []
      (run "r" ~answers:"x");
    misfit "calls-of-no-run"
      "calls do not fit in a run that the conversation has not" []
      (called "r" [ "c" ]);
    misfit "calls-of-a-run-over" "calls do not fit in a run that is over"
      [ started; stopped ] (called "r" [ "c" ]);
    misfit "call-again"
      "a call does not fit under the id of one its run made before"
      [ started; called "r" [ "c" ] ]
      (called "r" [ "d"; "c" ]);
    misfit "call-twice"
      "a call does not fit under the id of one that is made with it" [ started ]
      (called "r" [ "c"; "c" ]);
    misfit "result-of-no-run"
      "a result does not fit in a run that the conversation has not" []
      (returned "r" "c");
    misfit "result-of-a-run-over" "a result does not fit in a run that is over"
      [ started; called "r" [ "c" ]; stopped ]
      (returned "r" "c");
    misfit "result-of-no-call"
      "a result does not fit where the run has not made the call"
      [ started; called "r" [ "c" ] ]
      (returned "r" "d");
    misfit "result-again" "a result does not fit where the call has one"
      [ started; called "r" [ "c" ]; returned "r" "c" ]
      (returned "r" "c");
    misfit "end-of-no-run"
      "an end does not fit of a run that the conversation has not" [] stopped;
    misfit "end-again" "an end does not fit of a run that is over"
      [ started; stopped ] stopped;
  ]

let v =
  Author.table "archivist" "event-rule-cases" ~stamp
    {
      comment =
        "What each event of the record changes (ARCHIVIST.md § What each event \
         changes), in cases that definitions/tables/archivist/example_cases.ml \
         has none of. `events` is a whole stream, invented and as short as can \
         be, and `comesTo` is what an Archivist shows of it: a resource's \
         `view`; the vocabulary's `entityTypes` and `tagSchemas`; or a \
         `conversation`, with each of its `runs`. Where the last of a \
         conversation's events does not fit those before it, `doesNotFit` says \
         so: the events come to nothing, and the conversation cannot be read. \
         The streams are in one knowledge base, that of the example, but for \
         the vocabulary's, of which a knowledge base has one: each of those is \
         in one of its own. A conversation's messages are resources of other \
         cases. No case has the files its events name, and each checksum is \
         one letter over and over. Where a representation is in a view's list \
         says nothing, so any order will do.";
      cases =
        List.mapi
          (fun i case -> case (i + 1))
          (of_its_making @ of_its_files @ of_its_annotations @ of_the_vocabulary
         @ of_a_conversation @ that_do_not_fit);
    }
