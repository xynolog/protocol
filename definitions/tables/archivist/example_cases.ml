open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Archivist_example_cases
module Path_template = Xynolog_protocol.Path_template
module Yaml_text = Xynolog_protocol.Yaml_text

let str text : Yojson.Safe.t = `String text
let strs texts : Yojson.Safe.t = `List (List.map str texts)

(* ── Who is in it ────────────────────────────────────────────────────── *)

let domain = "kestrel-harbour.example"
let itself = "did:web:" ^ domain
let ada = itself ^ ":users:ada"
let bea = itself ^ ":users:bea"
let reader = itself ^ ":agents:reader"
let dispatcher = itself ^ ":agents:dispatcher"

let agent type_ did : Yojson.Safe.t =
  `Assoc [ ("@type", str type_); ("@id", str did) ]

(* What Ada is called now. *)
let ada_called = "Ada Thorne"

let as_agent did =
  agent (if did = ada || did = bea then "Person" else "Software") did

(* What the record says of a thing [requester] asked for and [maker] made. *)
let made_by ?requester maker =
  let requester = Option.value requester ~default:maker in
  [
    ("generator", as_agent maker);
    ("creator", as_agent requester);
    ( "wasAttributedTo",
      `List
        (List.map as_agent
           (if requester = maker then [ maker ] else [ requester; maker ])) );
  ]

let made_with name : Yojson.Safe.t = `List [ `Assoc [ ("name", str name) ] ]
let pencil = made_with "A pencil"
let model = made_with "qwen3.5:27b"
let extractor = made_with "PDFium"

(* ── What people wrote ───────────────────────────────────────────────── *)

(* A text, with the SHA-256 of its bytes, which the Archivist's suite holds it
   to. *)
type written = { text : string; checksum : string }

let size written = `Int (String.length written.text)

let first_letter =
  {
    text =
      "Dear Bea,\n\n\
       The boat came in to Kestrel Harbour on Tuesday. Captain Hale sends his \
       regards.\n\n\
       Ada\n";
    checksum =
      "d0387a76dba9d605cf59c4b5fab7dc5832fa919b2eacb98f6f9fb49ab9cbfb59";
  }

let letter =
  {
    text =
      "Dear Bea,\n\n\
       The boat came into Kestrel Harbour on Tuesday. Captain Hale sends his \
       regards.\n\n\
       Ada\n";
    checksum =
      "88dca82c05dbf38a9236813bf31aee2435996c5edc994b1717d669eec19c8289";
  }

let draft =
  {
    text = "boat in tuesday, tell bea, hale says hello\n";
    checksum =
      "74d1e0e0c33caf7905ee7b8c78d8554276fd92a969237192b22ac32e2f65505d";
  }

let note =
  {
    text = "Kestrel Harbour, Tuesday\n";
    checksum =
      "5e9dba65d47354b79db0d467684a37e5961ee41dad374a4a94dd5ac574e7f6a3";
  }

(* A PDF of one page, with one line on it. *)
let postcard =
  {
    text =
      "%PDF-1.4\n\
       1 0 obj\n\
       << /Type /Catalog /Pages 2 0 R >>\n\
       endobj\n\
       2 0 obj\n\
       << /Type /Pages /Kids [3 0 R] /Count 1 >>\n\
       endobj\n\
       3 0 obj\n\
       << /Type /Page /Parent 2 0 R /MediaBox [0 0 300 200] /Contents 4 0 R \
       /Resources << /Font << /F1 5 0 R >> >> >>\n\
       endobj\n\
       4 0 obj\n\
       << /Length 54 >>\n\
       stream\n\
       BT /F1 12 Tf 20 140 Td (Kestrel Harbour at dawn) Tj ET\n\
       endstream\n\
       endobj\n\
       5 0 obj\n\
       << /Type /Font /Subtype /Type1 /BaseFont /Courier >>\n\
       endobj\n\
       xref\n\
       0 6\n\
       0000000000 65535 f \n\
       0000000009 00000 n \n\
       0000000058 00000 n \n\
       0000000115 00000 n \n\
       0000000241 00000 n \n\
       0000000345 00000 n \n\
       trailer\n\
       << /Size 6 /Root 1 0 R >>\n\
       startxref\n\
       413\n\
       %%EOF\n";
    checksum =
      "944fc3a6ab6debbeefb553e412b68aa3eddfa140ff9ad1b088b5e96132c62379";
  }

(* Where each word of that line is: Courier at 12 points, 7.2 to a letter. *)
let postcard_text =
  {
    text =
      "{\"text\":\"Kestrel Harbour at \
       dawn\",\"lines\":[{\"p\":1,\"y\":140,\"h\":12,\"words\":[[20,50.4,0,7],[77.6,50.4,8,15],[135.2,14.4,16,18],[156.8,28.8,19,23]]}],\"method\":\"pdf-text-layer\",\"pdfClass\":\"A\"}";
    checksum =
      "99098d289ef8ee5d8a94556248092dc7e83b20d25db4a00de34dbf0e15648983";
  }

let question =
  {
    text = "When did the boat come in?\n";
    checksum =
      "9043621c542f42c32a1fe92b0dfd1a403d108749652a86b6e1f2ab349bcfa2d5";
  }

let answer =
  {
    text = "On a Tuesday, says Ada's letter.\n";
    checksum =
      "e0ac456f55369426413a7579f41bc8135e9b88209b8331d51d48b0a6536b3b40";
  }

let instructions =
  {
    text = "Answer from the knowledge base alone.\n";
    checksum =
      "e5fcf3844bd782f7e32baa93c58d7e44fe2569dfaa0448907b57b4855442ac77";
  }

let tools =
  {
    text =
      "[{\"description\":\"Read a \
       resource.\",\"name\":\"browse_resource\",\"parameters\":{\"properties\":{\"resourceId\":{\"type\":\"string\"}},\"required\":[\"resourceId\"],\"type\":\"object\"}}]";
    checksum =
      "571d4ece6ed873e80de16bb7e53c766a233f1b70609074e50dc0f58696de6b6b";
  }

(* ── Where it is ─────────────────────────────────────────────────────── *)

(* A thing with files of its own, and the shard of what they are filed by. *)
type filed = { id : string; shard : string }

let the_letter = { id = "3f9c1b7e5a2d4860b1c4e7f09a6d2358"; shard = "52/0e" }
let the_postcard = { id = "8b20d6f4c91e47a3a5d07c3e62f1b984"; shard = "dc/ff" }
let the_copy = { id = "c47e90a1d3b648f2965a1fe8037bd26c"; shard = "da/4d" }
let the_question = { id = "c96ec3506589e7fa3cb514f87f5939d2"; shard = "27/5c" }
let the_answer = { id = "033d718145bc6b2911232b27bfb9152c"; shard = "6e/1e" }

let the_instructions =
  { id = "e5fcf3844bd782f7e32baa93c58d7e44"; shard = "92/86" }

let the_tools = { id = "571d4ece6ed873e80de16bb7e53c766a"; shard = "e4/c5" }
let conversation = { id = "harbour"; shard = "d9/c3" }
let placed = Path_template.filled

let resource_stream { id; shard } =
  placed Layout.resource_stream [ ("shard", shard); ("resourceId", id) ]

let conversation_stream =
  placed Layout.conversation_stream
    [ ("shard", conversation.shard); ("conversationId", conversation.id) ]

let principal_stream shard did_hash =
  placed Layout.principal_stream [ ("shard", shard); ("didHash", did_hash) ]

let message { id; _ } = conversation_stream ^ "/" ^ id

let given { checksum; _ } =
  placed Layout.given_text [ ("contentChecksum", checksum) ]

let anchored_text { id; shard } content =
  placed Layout.anchored_text
    [
      ("shard", shard); ("resourceId", id); ("contentChecksum", content.checksum);
    ]

let letter_at = "letters/arrival.md"
let first_letter_at = "inbox/arrival.md"
let draft_at = "letters/arrival-draft.txt"
let note_at = "letters/arrival-note.txt"
let copy_at = "letters/arrival-copy.md"
let postcard_at = "postcards/dawn.pdf"
let uri path = str ("file://" ^ path)

(* ── What is recorded ────────────────────────────────────────────────── *)

(* The moment of the [n]th thing that happened. *)
let moment n = Printf.sprintf "2026-03-03T09:%02d:00.000Z" n
let at n = str (moment n)

(* The event [type_] of the [n]th moment, from [who], number [sequence] of its
   stream, and of the stream of [resource] where it is a resource's. *)
let event ?resource ?instrument n who type_ payload sequence : Yojson.Safe.t =
  let optional name =
    Option.fold ~none:[] ~some:(fun value -> [ (name, value) ])
  in
  `Assoc
    ([
       ( "id",
         str
           (Printf.sprintf "00000000-0000-4000-8000-%012d"
              ((n * 100) + sequence)) );
       ("type", str type_);
       ("timestamp", at n);
       ("userId", str who);
     ]
    @ optional "instrument" instrument
    @ optional "resourceId" (Option.map (fun { id; _ } -> str id) resource)
    @ [
        ("version", `Int 1);
        ("payload", `Assoc payload);
        ("metadata", `Assoc [ ("sequenceNumber", `Int sequence) ]);
      ])

(* The first file of the stream in [directory], which has all of [events]. *)
let stream directory events =
  {
    path =
      directory ^ "/"
      ^ Xynolog_protocol.Layout_rules.event_file_name Layout.event_file
          Layout.event_file.first;
    text =
      String.concat ""
        (List.mapi
           (fun i event -> Yojson.Safe.to_string (event (i + 1)) ^ "\n")
           events);
    value = None;
  }

let content_of ?(format = "text/markdown") name content path =
  [
    ("name", str name);
    ("format", str format);
    ("contentChecksum", str content.checksum);
    ("contentByteSize", size content);
    ("storageUri", uri path);
  ]

let at_checksum { id; _ } content : Yojson.Safe.t =
  `Assoc [ ("resourceId", str id); ("contentChecksum", str content.checksum) ]

(* An annotation of [exact], in the letter. *)
let annotation ?body ?requester n id motivation maker exact : Yojson.Safe.t =
  let start =
    Re.Group.start (Re.exec (Re.compile (Re.str exact)) letter.text) 0
  in
  `Assoc
    ([
       ("@context", str "http://www.w3.org/ns/anno.jsonld");
       ("type", str "Annotation");
       ("id", str id);
       ("motivation", str motivation);
       ( "target",
         `Assoc
           [
             ("type", str "SpecificResource");
             ("source", str the_letter.id);
             ( "selector",
               `List
                 [
                   `Assoc
                     [
                       ("type", str "TextPositionSelector");
                       ("start", `Int start);
                       ("end", `Int (start + String.length exact));
                     ];
                   `Assoc
                     [ ("type", str "TextQuoteSelector"); ("exact", str exact) ];
                 ] );
           ] );
     ]
    @ Option.fold ~none:[] ~some:(fun body -> [ ("body", body) ]) body
    @ (("created", at n) :: made_by ?requester maker))

let with_members more : Yojson.Safe.t -> Yojson.Safe.t = function
  | `Assoc members ->
      `Assoc
        (List.filter (fun (name, _) -> not (List.mem_assoc name more)) members
        @ more)
  | _ -> invalid_arg "no object"

let the_place = "a1f0c3d2e4b5968778695a4b3c2d1e0f"
let the_captain = "b2e1d4c3f5a6079869788b5a4d3c2e1f"
let the_remark = "c3d2e5f4a6b7180a5b6c7d8e9fa0b1c2"
let highlighted = annotation 12 the_place "highlighting" ada "Kestrel Harbour"

let a_person : Yojson.Safe.t =
  `Assoc
    [
      ("type", str "TextualBody");
      ("value", str "Person");
      ("purpose", str "tagging");
    ]

let linked =
  annotation 20 the_captain "linking" reader ~requester:bea
    ~body:(`List [ a_person ]) "Captain Hale"

let to_the_postcard : Yojson.Safe.t =
  `Assoc
    [
      ("type", str "SpecificResource");
      ("source", str the_postcard.id);
      ("purpose", str "linking");
    ]

let marking = [ ("jobId", str "job-1"); ("jobType", str "mark") ]
let marking_again = [ ("jobId", str "job-2"); ("jobType", str "mark") ]

let reading =
  [
    ("jobId", str "job-3");
    ("jobType", str "yield");
    ("yields", str "anchored-text");
  ]

let attempt n = [ ("attempt", `Int n); ("holder", str reader) ]
let for_bea = [ ("requester", str bea) ]
let annotations_made n = ("made", `Assoc [ ("annotations", `Int n) ])

let letter_events =
  let event ?instrument n = event ~resource:the_letter ?instrument n in
  let typed type_ = [ ("entityType", str type_) ] in
  [
    event ~instrument:pencil 1 ada "yield:created"
      (content_of "Arrival" first_letter first_letter_at
      @ [
          ("language", str "en");
          ("entityTypes", strs [ "Letter" ]);
          ("isDraft", `Bool false);
        ]
      @ made_by ada);
    event 2 ada "yield:moved"
      [ ("fromUri", uri first_letter_at); ("toUri", uri letter_at) ];
    event 3 ada "yield:updated"
      [
        ("contentChecksum", str letter.checksum);
        ("contentByteSize", size letter);
      ];
    event 4 ada "yield:representation-added"
      [
        ( "representation",
          `Assoc
            [
              ("mediaType", str "text/plain");
              ("checksum", str draft.checksum);
              ("byteSize", size draft);
              ("rel", str "source");
              ("storageUri", uri draft_at);
            ] );
      ];
    event 5 bea "yield:representation-added"
      [
        ( "representation",
          `Assoc
            [
              ("mediaType", str "text/plain");
              ("checksum", str note.checksum);
              ("byteSize", size note);
              ("rel", str "other");
              ("storageUri", uri note_at);
            ] );
      ];
    event 6 bea "yield:representation-removed"
      [ ("checksum", str note.checksum) ];
    event 9 ada "mark:entity-tag-added" (typed "Event");
    event 10 ada "mark:entity-tag-added" (typed "Product");
    event 11 ada "mark:entity-tag-removed" (typed "Product");
    event ~instrument:pencil 12 ada "mark:added" [ ("annotation", highlighted) ];
    event 15 dispatcher "job:assigned" (marking @ attempt 1 @ for_bea);
    event 16 dispatcher "job:failed"
      (marking @ attempt 1
      @ [
          ("error", str "the model was unavailable");
          ("failureClass", str "transient");
          ("willRetry", `Bool true);
          annotations_made 0;
        ]);
    event 17 dispatcher "job:assigned" (marking @ attempt 2 @ for_bea);
    event 18 dispatcher "job:released" (marking @ attempt 2);
    event 19 dispatcher "job:assigned" (marking @ attempt 3 @ for_bea);
    event ~instrument:model 20 reader "mark:added"
      [ ("annotation", linked); ("jobId", str "job-1") ];
    event 21 dispatcher "job:completed"
      (marking @ attempt 3
      @ [ annotations_made 1; ("result", `Assoc [ ("found", `Int 1) ]) ]);
    event 22 bea "mark:body-updated"
      [
        ("annotationId", str the_captain);
        ( "operations",
          `List [ `Assoc [ ("op", str "add"); ("item", to_the_postcard) ] ] );
      ];
    event 23 bea "mark:added"
      [
        ( "annotation",
          annotation 23 the_remark "commenting" bea "on Tuesday"
            ~body:
              (`List
                 [
                   `Assoc
                     [
                       ("type", str "TextualBody");
                       ("value", str "Or was it Monday?");
                       ("purpose", str "commenting");
                     ];
                 ]) );
      ];
    event 24 bea "mark:removed" [ ("annotationId", str the_remark) ];
    event 25 dispatcher "job:assigned" (marking_again @ attempt 1 @ for_bea);
    event 26 dispatcher "job:cancel-accepted"
      (marking_again @ attempt 1 @ [ ("cancelRequestedBy", str bea) ]);
    event 27 dispatcher "job:cancelled"
      (marking_again @ attempt 1 @ for_bea
      @ [ ("cancelRequestedBy", str bea); annotations_made 0 ]);
    event 28 ada "mark:archived" [ ("reason", str "Put away by mistake") ];
    event 29 ada "mark:unarchived" [];
  ]

let text_of_the_postcard =
  [
    ("mediaType", str Definitions_schemas.Page_anchored_text.media_type);
    ("checksum", str postcard_text.checksum);
    ("byteSize", size postcard_text);
    ("rel", str "anchored-text");
    ("contentChecksum", str postcard.checksum);
    ("storageUri", uri (anchored_text the_postcard postcard));
  ]

let postcard_events =
  let event ?instrument n = event ~resource:the_postcard ?instrument n in
  [
    event 7 bea "yield:created"
      (content_of ~format:"application/pdf" "Kestrel Harbour at dawn" postcard
         postcard_at
      @ [ ("entityTypes", strs [ "Location" ]); ("isDraft", `Bool false) ]
      @ made_by bea);
    event 30 dispatcher "job:assigned" (reading @ attempt 1 @ for_bea);
    event ~instrument:extractor 31 reader "yield:representation-added"
      [
        ("representation", `Assoc text_of_the_postcard); ("jobId", str "job-3");
      ];
    event 32 dispatcher "job:completed"
      (reading @ attempt 1
      @ [
          ("made", `Assoc [ ("anchoredText", str postcard_text.checksum) ]);
          ( "result",
            `Assoc
              [
                ("anchoredText", str "added");
                ("contentChecksum", str postcard.checksum);
              ] );
        ]);
  ]

let copy_events =
  let event n = event ~resource:the_copy n in
  [
    event 33 ada "yield:cloned"
      (content_of "Arrival, a copy" letter copy_at
      @ [
          ("parentResourceId", str the_letter.id);
          ("entityTypes", strs [ "Letter"; "Event" ]);
          ("language", str "en");
        ]
      @ made_by ada);
    event 34 ada "mark:archived" [];
  ]

(* The one event of the resource of a file made for the conversation. *)
let made_for_it ?instrument ?format n resource made_as name content path =
  stream (resource_stream resource)
    [
      event ~resource ?instrument n ada "yield:created"
        (content_of ?format name content path
        @ [
            ("entityTypes", `List []);
            ("isDraft", `Bool false);
            ("madeAs", str made_as);
          ]
        @ made_by ada);
    ]

let a_call =
  [
    ("callId", str "call-1");
    ("tool", str "browse_resource");
    ("arguments", `Assoc [ ("resourceId", str the_letter.id) ]);
  ]

let conversation_events =
  let of_it members = ("conversationId", str conversation.id) :: members in
  let of_run id members = of_it (("runId", str id) :: members) in
  let run id =
    of_run id
      [
        ("answersTurnId", str "q-1");
        ( "given",
          `List
            [
              at_checksum the_instructions instructions;
              at_checksum the_tools tools;
            ] );
        ("shownFromTurnId", str "q-1");
      ]
  in
  [
    event ~instrument:pencil 40 ada "yield:turn-added"
      (of_it
         [
           ("turnId", str "q-1"); ("message", at_checksum the_question question);
         ]);
    event ~instrument:model 43 ada "conversation:run-started" (run "run-1");
    event ~instrument:model 44 ada "conversation:tools-called"
      (of_run "run-1"
         [
           ("said", str "I will look at the letter.");
           ("calls", `List [ `Assoc a_call ]);
         ]);
    event 45 ada "conversation:tool-returned"
      (of_run "run-1"
         [
           ("callId", str "call-1");
           ("outcome", str "returned");
           ("told", str letter.text);
         ]);
    event ~instrument:model 47 ada "yield:turn-added"
      (of_it
         [
           ("turnId", str "a-1");
           ("priorTurnId", str "q-1");
           ("message", at_checksum the_answer answer);
           ("runId", str "run-1");
         ]);
    event 48 ada "mark:conversation-named"
      (of_it [ ("name", str "The boat's arrival") ]);
    event ~instrument:model 49 ada "conversation:run-started" (run "run-2");
    event 50 ada "conversation:run-ended"
      (of_run "run-2" [ ("outcome", str "stopped") ]);
  ]

let parts_of_a_letter : Yojson.Safe.t =
  `Assoc
    [
      ("id", str "letter-parts");
      ("name", str "The parts of a letter");
      ("description", str "What each part of a letter is for.");
      ("domain", str "correspondence");
      ( "tags",
        `List
          [
            `Assoc
              [
                ("name", str "Greeting");
                ("description", str "Who the letter is to.");
                ("examples", strs [ "Dear Bea," ]);
              ];
          ] );
    ]

let vocabulary_events =
  let type_added n who type_ =
    event n who "frame:entity-type-added" [ ("entityType", str type_) ]
  in
  List.map (type_added 0 itself) Default_entity_types.seeded
  @ [
      event 8 bea "frame:tag-schema-added" [ ("schema", parts_of_a_letter) ];
      type_added 35 ada "Letter";
    ]

let profiled n did name =
  event n did "principal:profiled" [ ("name", str name) ]

(* ── The stack's documents ───────────────────────────────────────────── *)

let document path value =
  { path; text = Yaml_text.of_json value; value = Some value }

let member name value : string * Yojson.Safe.t = (name, value)
let holding name members = member name (`Assoc members)

let resource_document kind name spec : Yojson.Safe.t =
  `Assoc
    [
      ("apiVersion", str "xynolog.org/v1alpha1");
      ("kind", str kind);
      holding "metadata" [ ("name", str name) ];
      holding "spec" spec;
    ]

let running ?(more = []) image =
  [
    ("image", str image);
    holding "resources" [ holding "limits" [ ("memory", str "2G") ] ];
  ]
  @ more

let project : Yojson.Safe.t =
  `Assoc
    [
      holding "project" [ ("name", str "Kestrel Harbour") ];
      holding "git" [ ("sync", `Bool false) ];
      holding "site"
        [ ("domain", str domain); ("siteName", str "Kestrel Harbour") ];
    ]

let knowledge_base =
  resource_document "KnowledgeBase" "harbour"
    [
      ("logLevel", str "info");
      holding "gateway"
        (running "registry.example/gateway:1"
           ~more:
             [ ("port", `Int 4000); ("publicURL", str "http://localhost:4000") ]);
      holding "dispatcher" (running "registry.example/dispatcher:1");
      holding "archivist" (running "registry.example/archivist:1");
      holding "messaging"
        (running "registry.example/nats:1"
           ~more:
             [
               holding "jobs" [ ("type", str "jetstream") ];
               holding "signal" [ ("type", str "in-process") ];
             ]);
      holding "issuer"
        [
          holding "shared" [ ("accessTokenLifespan", `Int 300) ];
          ("subjectClaim", str "sub");
        ];
    ]

let knowledge_index =
  resource_document "KnowledgeIndex" "index"
    [
      ("knowledgeBase", str "harbour");
      ("logLevel", str "info");
      holding "graph"
        (running "registry.example/neo4j:1"
           ~more:[ ("type", str "neo4j"); ("username", str "neo4j") ]);
      holding "vectors" [ ("type", str "qdrant"); ("shared", `Assoc []) ];
      holding "embedding"
        [
          ("type", str "ollama");
          ("model", str "nomic-embed-text");
          holding "chunking" [ ("chunkSize", `Int 512); ("overlap", `Int 64) ];
        ];
      holding "librarian"
        (running "registry.example/librarian:1"
           ~more:
             [
               holding "gather" [ ("settleTimeoutMs", `Int 15000) ];
               holding "search" [ ("semanticFloor", `Float 0.6) ];
             ]);
      holding "smelter" (running "registry.example/smelter:1");
      holding "weaver" (running "registry.example/weaver:1");
    ]

let inference =
  let engine = [ ("provider", str "ollama"); ("model", str "qwen3.5:27b") ] in
  let each names = List.map (fun name -> holding name engine) names in
  resource_document "Inference" "ollama"
    [
      holding "providers" [ ("ollama", `Assoc []) ];
      holding "engines"
        [
          holding "actors" (each [ "gatherer"; "matcher" ]);
          holding "jobs"
            [
              holding "mark"
                (each
                   [
                     "linking";
                     "highlighting";
                     "assessing";
                     "commenting";
                     "tagging";
                   ]);
              holding "yield" (each [ "resource" ]);
            ];
        ];
    ]

(* ── What it adds up to ──────────────────────────────────────────────── *)

let file path text = { path; text; value = None }

(* The view of a resource whose stream has [events] events, the last of them
   the [last]th thing that happened. *)
let view ?(annotations = []) ~events ~last resource descriptor =
  {
    path =
      placed Derived.view
        [ ("shard", resource.shard); ("resourceId", resource.id) ];
    value =
      `Assoc
        [
          ( "resource",
            `Assoc
              (("@context", str "https://schema.org/")
              :: ("@id", str resource.id)
              :: descriptor) );
          ( "annotations",
            `Assoc
              [
                ("resourceId", str resource.id);
                ("annotations", `List annotations);
                ("version", `Int events);
                ("updatedAt", at last);
              ] );
          ("lastSequence", `Int events);
        ];
  }

let display ?(format = "text/markdown") ?(more = []) content path :
    Yojson.Safe.t =
  `Assoc
    ([
       ("mediaType", str format);
       ("checksum", str content.checksum);
       ("byteSize", size content);
       ("rel", str "display");
       ("storageUri", uri path);
     ]
    @ more)

let views =
  [
    view the_letter
      ~events:(List.length letter_events)
      ~last:29
      ~annotations:
        [
          with_members [ ("instrument", pencil) ] highlighted;
          with_members
            [
              ("instrument", model);
              ("body", `List [ a_person; to_the_postcard ]);
              ("modified", at 22);
            ]
            linked;
        ]
      ([
         ("name", str "Arrival");
         ("entityTypes", strs [ "Letter"; "Event" ]);
         ("archived", `Bool false);
         ("isDraft", `Bool false);
         ("dateCreated", at 1);
         ("dateModified", at 3);
         ("instrument", pencil);
         ( "representations",
           `List
             [
               display letter letter_at ~more:[ ("language", str "en") ];
               `Assoc
                 [
                   ("mediaType", str "text/plain");
                   ("checksum", str draft.checksum);
                   ("byteSize", size draft);
                   ("rel", str "source");
                   ("storageUri", uri draft_at);
                   ("created", at 4);
                   ("generator", as_agent ada);
                 ];
             ] );
       ]
      @ List.remove_assoc "creator" (made_by ada));
    view the_postcard
      ~events:(List.length postcard_events)
      ~last:32
      ([
         ("name", str "Kestrel Harbour at dawn");
         ("entityTypes", strs [ "Location" ]);
         ("archived", `Bool false);
         ("isDraft", `Bool false);
         ("dateCreated", at 7);
         ( "representations",
           `List
             [
               display ~format:"application/pdf" postcard postcard_at;
               `Assoc
                 (text_of_the_postcard
                 @ [
                     ("instrument", extractor);
                     ("created", at 31);
                     ("generator", as_agent reader);
                   ]);
             ] );
       ]
      @ List.remove_assoc "creator" (made_by bea));
    view the_copy ~events:(List.length copy_events) ~last:34
      ([
         ("name", str "Arrival, a copy");
         ("entityTypes", strs [ "Letter"; "Event" ]);
         ("archived", `Bool true);
         ("dateCreated", at 33);
         ("sourceResourceId", str the_letter.id);
         ( "representations",
           `List [ display letter copy_at ~more:[ ("language", str "en") ] ] );
       ]
      @ List.remove_assoc "creator" (made_by ada));
  ]

(* The view of a resource made for the conversation. *)
let view_of_made ?instrument ?format n resource made_as name content path =
  let instrument =
    Option.fold ~none:[] ~some:(fun i -> [ ("instrument", i) ]) instrument
  in
  view resource ~events:1 ~last:n
    ([
       ("name", str name);
       ("entityTypes", `List []);
       ("archived", `Bool false);
       ("isDraft", `Bool false);
       ("madeAs", str made_as);
       ("dateCreated", at n);
       ( "representations",
         `List [ display ?format content path ~more:instrument ] );
     ]
    @ instrument
    @ List.remove_assoc "creator" (made_by ada))

(* Of each resource made for the conversation: its stream's file, its view, and
   its own file. *)
let made ?instrument ?format n resource made_as name content path =
  ( made_for_it ?instrument ?format n resource made_as name content path,
    view_of_made ?instrument ?format n resource made_as name content path,
    file path content.text )

let made_for_the_conversation =
  [
    made ~instrument:pencil 39 the_question "message"
      "When did the boat come in?" question (message the_question);
    made ~format:"text/plain" 41 the_instructions "instructions" "Instructions"
      instructions (given instructions);
    made ~format:"application/json" 42 the_tools "tool-definitions"
      "Tool definitions" tools (given tools);
    made ~instrument:model 46 the_answer "message" "On a Tuesday" answer
      (message the_answer);
  ]

let kept_at (path, resource, (hash, shard)) =
  {
    path = placed Derived.storage_uri [ ("shard", shard); ("uriHash", hash) ];
    value = `Assoc [ ("uri", uri path); ("resourceId", str resource.id) ];
  }

let index =
  [
    ( letter_at,
      the_letter,
      ( "a29ef36132f2069f4895345d2514415cb778cdce8e678a6ce6a9622a7ef42dcf",
        "24/f4" ) );
    ( draft_at,
      the_letter,
      ( "3dd6ed28e0e935caf91096a69def0f08a71932a1eb79957ae6cbc5b9182c82d5",
        "10/6f" ) );
    ( copy_at,
      the_copy,
      ( "7e954cf618d3cf3dde076776bb4a705d3191fce3b311c21c078f24b3c09f00e4",
        "fe/84" ) );
    ( postcard_at,
      the_postcard,
      ( "144ae58c20f74ad6ea39ceee3820a47ae3fe9a1e30e80fe799624dbe3c784f9b",
        "f7/02" ) );
    ( anchored_text the_postcard postcard,
      the_postcard,
      ( "14dbfcf281340f03fc59b713a10aef1e0cce9101dd541ff74460af26d66d133e",
        "c1/0d" ) );
    ( message the_question,
      the_question,
      ( "3b2dac6b2a4cc1bb74a8861d44f11bbcb17996733b4ab854064db32a62813992",
        "34/d7" ) );
    ( message the_answer,
      the_answer,
      ( "10ce9d48f8ea6309b3cb3dc725df834fab0588a7275a01a33ccbda559584e1c6",
        "ca/51" ) );
    ( given instructions,
      the_instructions,
      ( "fba04beadeceb668ae757c3d7794eae6421e025bbd56eba8d714f1512b285512",
        "1a/75" ) );
    ( given tools,
      the_tools,
      ( "2c739cf875127e40cfcc96310472c5b56e703a38b0470fc3e35363340f9c2116",
        "b5/13" ) );
  ]

let projections =
  [
    {
      path = Derived.entity_types;
      value =
        `Assoc
          [
            ( "entityTypes",
              strs (List.sort compare ("Letter" :: Default_entity_types.seeded))
            );
          ];
    };
    {
      path = Derived.tag_schemas;
      value = `Assoc [ ("tagSchemas", `List [ parts_of_a_letter ]) ];
    };
    {
      path = Derived.profiles;
      value =
        `Assoc
          [
            ( "profiles",
              `Assoc
                (List.map
                   (fun (did, name, n) ->
                     (did, `Assoc [ ("name", str name); ("since", at n) ]))
                   [
                     (reader, "The Reader", 14);
                     (ada, ada_called, 37);
                     (bea, "Bea Lindqvist", 38);
                   ]) );
          ];
    };
  ]

(* An answer names whoever it mentions, by their profile. *)
let ada_named = with_members [ ("name", str ada_called) ] (as_agent ada)

let run_of_it ?(more = []) n id state ended : Yojson.Safe.t =
  `Assoc
    ([
       ("runId", str id);
       ("answersTurnId", str "q-1");
       ( "given",
         `List
           [
             at_checksum the_instructions instructions;
             at_checksum the_tools tools;
           ] );
       ("shownFromTurnId", str "q-1");
       ("by", ada_named);
       ("instrument", model);
       ("started", at n);
       ("state", str state);
       ("ended", at ended);
     ]
    @ more)

let first_run = run_of_it 43 "run-1" "answered" 47
let second_run = run_of_it 49 "run-2" "stopped" 50

let conversations =
  let detail run steps : Yojson.Safe.t =
    `Assoc
      [
        ("conversationId", str conversation.id);
        ("run", run);
        ("steps", `List steps);
      ]
  in
  [
    {
      conversation =
        `Assoc
          [
            ("conversationId", str conversation.id);
            ("title", str "The boat's arrival");
            ("name", str "The boat's arrival");
            ( "turns",
              `List
                [
                  `Assoc
                    [
                      ("turnId", str "q-1");
                      ("message", at_checksum the_question question);
                      ("by", ada_named);
                      ("instrument", pencil);
                      ("added", at 40);
                    ];
                  `Assoc
                    [
                      ("turnId", str "a-1");
                      ("priorTurnId", str "q-1");
                      ("message", at_checksum the_answer answer);
                      ("runId", str "run-1");
                      ("by", ada_named);
                      ("instrument", model);
                      ("added", at 47);
                    ];
                ] );
            ("runs", `List [ first_run; second_run ]);
          ];
      runs =
        [
          detail first_run
            [
              `Assoc
                [
                  ("said", str "I will look at the letter.");
                  ( "calls",
                    `List
                      [
                        `Assoc
                          (a_call
                          @ [
                              ( "result",
                                `Assoc
                                  [
                                    ("outcome", str "returned");
                                    ("told", str letter.text);
                                    ("by", ada_named);
                                    ("returned", at 45);
                                  ] );
                            ]);
                      ] );
                  ("by", ada_named);
                  ("instrument", model);
                  ("called", at 44);
                ];
            ];
          detail second_run [];
        ];
    };
  ]

let v =
  Author.table "archivist" "example-cases" ~stamp
    {
      comment =
        "Each case is a whole knowledge base, small and invented: every kind \
         of file that definitions/tables/archivist/layout.ml lists, every \
         event the record has, and what they add up to. `content` is what \
         people wrote, outside the knowledge base's folder; `files` is what is \
         in the folder; and `derived` is what an Archivist started on the two \
         makes of them, each file of which \
         definitions/tables/archivist/derived.ml lists the kind. \
         `conversations` is what it answers of each conversation, and of each \
         run of one, naming whoever it mentions by their profile, and no file \
         holds it. Whoever writes a reader of the folder may hold it to this: \
         given `files`, it comes to `derived` and `conversations`. Where one \
         says something in an order that is not stated for it, any order will \
         do.";
      cases =
        [
          {
            why = "a harbour's letters, and a conversation about one";
            content =
              [
                { path = letter_at; text = letter.text };
                { path = draft_at; text = draft.text };
                { path = copy_at; text = letter.text };
                { path = postcard_at; text = postcard.text };
              ];
            files =
              [
                document Layout.project_file project;
                document Layout.knowledge_base knowledge_base;
                document Layout.knowledge_index knowledge_index;
                document (Layout.inference "ollama") inference;
                stream Layout.vocabulary_stream vocabulary_events;
                stream
                  (principal_stream "d2/3f"
                     "ddb081c6171cfceedd4d16d70c4d4042c8f575a7bb859b026a0f807df81d1396")
                  [ profiled 13 ada "Ada"; profiled 37 ada ada_called ];
                stream
                  (principal_stream "ce/5f"
                     "dc369f5ac50cb11a5282951af34c3bb7eb796bea726efe3416e8c41b3871a563")
                  [ profiled 38 bea "Bea Lindqvist" ];
                stream
                  (principal_stream "96/c4"
                     "349aa17f58ec95351554858ef2d59105001d0dd8de8c5a1be2da97a5f44a2a4d")
                  [ profiled 14 reader "The Reader" ];
                stream (resource_stream the_letter) letter_events;
                stream (resource_stream the_postcard) postcard_events;
                file (anchored_text the_postcard postcard) postcard_text.text;
                stream (resource_stream the_copy) copy_events;
                stream conversation_stream conversation_events;
              ]
              @ List.concat_map
                  (fun (stream, _, file) -> [ stream; file ])
                  made_for_the_conversation;
            derived =
              views
              @ List.map (fun (_, view, _) -> view) made_for_the_conversation
              @ projections @ List.map kept_at index;
            conversations;
          };
        ];
    }
