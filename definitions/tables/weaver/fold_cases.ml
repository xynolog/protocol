open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Weaver_fold_cases

(* An event of the conversation c-1, as the bus carries it. *)
let recorded n type_ payload =
  `Assoc
    [
      ("id", `String (Printf.sprintf "evt-%d" n));
      ("type", `String type_);
      ("timestamp", `String (Printf.sprintf "2020-03-04T05:06:0%d.000Z" n));
      ("userId", `String "did:web:example.org:users:ada");
      ("version", `Int 1);
      ("payload", `Assoc (("conversationId", `String "c-1") :: payload));
      ("metadata", `Assoc [ ("sequenceNumber", `Int n) ]);
    ]

let asking =
  `Assoc
    [
      ("@type", `String "Person");
      ("@id", `String "did:web:example.org:users:ada");
    ]

let resource_at id =
  `Assoc
    [ ("resourceId", `String id); ("contentChecksum", `String "sha256:abc") ]

let turn ?after ?run n turn_id ~says =
  let optional name =
    Option.fold ~none:[] ~some:(fun v -> [ (name, `String v) ])
  in
  recorded n "yield:turn-added"
    ((("turnId", `String turn_id) :: optional "priorTurnId" after)
    @ optional "runId" run
    @ [ ("message", resource_at says) ])

let run n run_id ~answers ~given =
  recorded n "conversation:run-started"
    [
      ("runId", `String run_id);
      ("answersTurnId", `String answers);
      ("shownFromTurnId", `String "t-1");
      ("given", `List (List.map resource_at given));
    ]

let held ?after turn_id ~says :
    Xynolog_protocol.Tables.Weaver_fold_cases.turns_item =
  { turn_id; prior_turn_id = after; resource_id = says }

let v =
  Author.table "weaver" "fold-cases" ~stamp
    {
      comment =
        "What the Weaver's fold does to the graph, as every implementation of \
         the Weaver must do it: a history of recorded events, and the graph it \
         leaves. Every Weaver runs every case, in whatever language it is \
         written. `history` is the events as the Weaver is given them, in the \
         order they are delivered, each as the bus carries a recorded event (a \
         StoredEventResponse, with the payload the bus registry names for its \
         channel): an event that appears twice is delivered twice. `graph` is \
         what the graph then holds, as a store answers it: its `resources`, \
         its `annotations` (each as the graph's annotation codec says the \
         graph holds it, which is not all a view holds) and its \
         `conversations` (each as definitions/tables/graph/store_cases.ml's \
         `conversationRead` answers it). Resources, annotations, \
         conversations, a resource's entity types, and a conversation's turns \
         and the texts given in it are sets: no order of theirs is stated. \
         `applied` is, for each resource, the last event of its log the Weaver \
         has taken, which it also signals on `weave:applied`: a Weaver follows \
         the record (contract/TRANSPORT-CONTRACT.md § What repairs a passing \
         frame), and an event the graph cannot take as recorded is taken as \
         nothing. `refused` is how many such events there were, where there \
         are any. The graph says what the record says: a resource's date and \
         an updated annotation's `modified` are the moments their events were \
         recorded, who a thing is by is who its event records, and what an \
         annotation was made with is what its event states beside its sender, \
         so that a check of the graph against the record's views finds nothing \
         to repair in a graph the fold has just built. What a rebuild, a \
         catch-up and a reconcile do are not here: they are the service's, and \
         its suite's. Add a case here before changing an implementation.";
      cases =
        [
          {
            why =
              "a created resource is in the graph as its event records it: \
               named and typed by the payload, dated when the event was \
               recorded and not when it was applied, and by the parties the \
               record derived, here the one that asked and the software that \
               did the work. What it was made with is the view's to show, and \
               not the graph's";
            history =
              [
                `Assoc
                  [
                    ("id", `String "evt-1");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ( "userId",
                      `String "did:web:example.org:agents:xynolog-worker" );
                    ( "instrument",
                      `List
                        [
                          `Assoc
                            [
                              ("name", `String "gemma3:27b");
                              ("provider", `String "ollama");
                            ];
                        ] );
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-1");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-1");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Software");
                                ( "@id",
                                  `String
                                    "did:web:example.org:agents:xynolog-worker"
                                );
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `List
                              [
                                `Assoc
                                  [
                                    ("@type", `String "Person");
                                    ( "@id",
                                      `String "did:web:example.org:users:ada" );
                                  ];
                                `Assoc
                                  [
                                    ("@type", `String "Software");
                                    ( "@id",
                                      `String
                                        "did:web:example.org:agents:xynolog-worker"
                                    );
                                  ];
                              ] );
                          ("entityTypes", `List [ `String "Place" ]);
                          ("storageUri", `String "file:///kb/res-1.md");
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
              ];
            graph =
              {
                resources =
                  [
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-1");
                        ("name", `String "Name of res-1");
                        ("entityTypes", `List [ `String "Place" ]);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-1");
                                  ("rel", `String "display");
                                  ("storageUri", `String "file:///kb/res-1.md");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `List
                            [
                              `Assoc
                                [
                                  ("@type", `String "Person");
                                  ( "@id",
                                    `String "did:web:example.org:users:ada" );
                                ];
                              `Assoc
                                [
                                  ("@type", `String "Software");
                                  ( "@id",
                                    `String
                                      "did:web:example.org:agents:xynolog-worker"
                                  );
                                ];
                            ] );
                      ];
                  ];
                annotations = [];
                conversations = [];
              };
            applied = [ ("res-1", 1) ];
            refused = None;
          };
          {
            why = "the same event delivered twice is applied once";
            history =
              [
                `Assoc
                  [
                    ("id", `String "evt-3");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-1");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-1");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-3");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-1");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-1");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
              ];
            graph =
              {
                resources =
                  [
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-1");
                        ("name", `String "Name of res-1");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-1");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                  ];
                annotations = [];
                conversations = [];
              };
            applied = [ ("res-1", 1) ];
            refused = None;
          };
          {
            why =
              "archiving and unarchiving set the one flag, and the last one \
               stands";
            history =
              [
                `Assoc
                  [
                    ("id", `String "evt-4");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-1");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-1");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-5");
                    ("type", `String "mark:archived");
                    ("timestamp", `String "2020-03-04T05:06:05.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ("payload", `Assoc []);
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-6");
                    ("type", `String "mark:unarchived");
                    ("timestamp", `String "2020-03-04T05:06:06.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ("payload", `Assoc []);
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-7");
                    ("type", `String "mark:archived");
                    ("timestamp", `String "2020-03-04T05:06:07.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ("payload", `Assoc [ ("reason", `String "superseded") ]);
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 4) ]);
                  ];
              ];
            graph =
              {
                resources =
                  [
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-1");
                        ("name", `String "Name of res-1");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-1");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool true);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                  ];
                annotations = [];
                conversations = [];
              };
            applied = [ ("res-1", 4) ];
            refused = None;
          };
          {
            why =
              "an added annotation is by the creator its event records, who \
               asked for it, and not by the party that sent the event, which \
               did the work; that party is kept as its generator, and what it \
               says it did the work with as its instrument, and who it is \
               attributed to is the views' to keep";
            history =
              [
                `Assoc
                  [
                    ("id", `String "evt-8");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-1");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-1");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-9");
                    ("type", `String "mark:added");
                    ("timestamp", `String "2020-03-04T05:06:09.000Z");
                    ( "userId",
                      `String "did:web:example.org:agents:xynolog-worker" );
                    ( "instrument",
                      `List
                        [
                          `Assoc
                            [
                              ("name", `String "gemma3:27b");
                              ("provider", `String "ollama");
                              ("settings", `Assoc [ ("temperature", `Int 0) ]);
                            ];
                        ] );
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("type", `String "Annotation");
                                ("id", `String "ann-1");
                                ("motivation", `String "highlighting");
                                ( "target",
                                  `Assoc
                                    [
                                      ("source", `String "res-1");
                                      ( "selector",
                                        `Assoc
                                          [
                                            ("type", `String "TextQuoteSelector");
                                            ("exact", `String "Black Hawk");
                                          ] );
                                    ] );
                                ( "creator",
                                  `Assoc
                                    [
                                      ("@type", `String "Person");
                                      ( "@id",
                                        `String "did:web:example.org:users:ada"
                                      );
                                    ] );
                                ("created", `String "2020-03-04T05:06:30.000Z");
                                ( "generator",
                                  `Assoc
                                    [
                                      ("@type", `String "Software");
                                      ( "@id",
                                        `String
                                          "did:web:example.org:agents:xynolog-worker"
                                      );
                                    ] );
                                ( "wasAttributedTo",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("@type", `String "Person");
                                          ( "@id",
                                            `String
                                              "did:web:example.org:users:ada" );
                                        ];
                                      `Assoc
                                        [
                                          ("@type", `String "Software");
                                          ( "@id",
                                            `String
                                              "did:web:example.org:agents:xynolog-worker"
                                          );
                                        ];
                                    ] );
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                  ];
              ];
            graph =
              {
                resources =
                  [
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-1");
                        ("name", `String "Name of res-1");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-1");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                  ];
                annotations =
                  [
                    `Assoc
                      [
                        ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                        ("type", `String "Annotation");
                        ("id", `String "ann-1");
                        ("motivation", `String "highlighting");
                        ( "target",
                          `Assoc
                            [
                              ("source", `String "res-1");
                              ( "selector",
                                `Assoc
                                  [
                                    ("type", `String "TextQuoteSelector");
                                    ("exact", `String "Black Hawk");
                                  ] );
                            ] );
                        ( "creator",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:30.000Z");
                        ( "generator",
                          `Assoc
                            [
                              ("@type", `String "Software");
                              ( "@id",
                                `String
                                  "did:web:example.org:agents:xynolog-worker" );
                            ] );
                        ( "instrument",
                          `List
                            [
                              `Assoc
                                [
                                  ("name", `String "gemma3:27b");
                                  ("provider", `String "ollama");
                                  ( "settings",
                                    `Assoc [ ("temperature", `Int 0) ] );
                                ];
                            ] );
                      ];
                  ];
                conversations = [];
              };
            applied = [ ("res-1", 2) ];
            refused = None;
          };
          {
            why =
              "an annotation somebody made themselves has them as its creator \
               and as its generator, and as its instrument the things they say \
               they made it with, in their order";
            history =
              [
                `Assoc
                  [
                    ("id", `String "evt-72");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-1");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-1");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-73");
                    ("type", `String "mark:added");
                    ("timestamp", `String "2020-03-04T05:06:09.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ( "instrument",
                      `List
                        [
                          `Assoc [ ("name", `String "iPad") ];
                          `Assoc [ ("name", `String "Apple Pencil") ];
                        ] );
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("type", `String "Annotation");
                                ("id", `String "ann-1");
                                ("motivation", `String "highlighting");
                                ( "target",
                                  `Assoc
                                    [
                                      ("source", `String "res-1");
                                      ( "selector",
                                        `Assoc
                                          [
                                            ("type", `String "TextQuoteSelector");
                                            ("exact", `String "Black Hawk");
                                          ] );
                                    ] );
                                ( "creator",
                                  `Assoc
                                    [
                                      ("@type", `String "Person");
                                      ( "@id",
                                        `String "did:web:example.org:users:ada"
                                      );
                                    ] );
                                ("created", `String "2020-03-04T05:06:30.000Z");
                                ( "generator",
                                  `Assoc
                                    [
                                      ("@type", `String "Person");
                                      ( "@id",
                                        `String "did:web:example.org:users:ada"
                                      );
                                    ] );
                                ( "wasAttributedTo",
                                  `Assoc
                                    [
                                      ("@type", `String "Person");
                                      ( "@id",
                                        `String "did:web:example.org:users:ada"
                                      );
                                    ] );
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                  ];
              ];
            graph =
              {
                resources =
                  [
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-1");
                        ("name", `String "Name of res-1");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-1");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                  ];
                annotations =
                  [
                    `Assoc
                      [
                        ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                        ("type", `String "Annotation");
                        ("id", `String "ann-1");
                        ("motivation", `String "highlighting");
                        ( "target",
                          `Assoc
                            [
                              ("source", `String "res-1");
                              ( "selector",
                                `Assoc
                                  [
                                    ("type", `String "TextQuoteSelector");
                                    ("exact", `String "Black Hawk");
                                  ] );
                            ] );
                        ( "creator",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:30.000Z");
                        ( "generator",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                        ( "instrument",
                          `List
                            [
                              `Assoc [ ("name", `String "iPad") ];
                              `Assoc [ ("name", `String "Apple Pencil") ];
                            ] );
                      ];
                  ];
                conversations = [];
              };
            applied = [ ("res-1", 2) ];
            refused = None;
          };
          {
            why =
              "an annotation added twice is in the graph once, under the id \
               its event gave it";
            history =
              [
                `Assoc
                  [
                    ("id", `String "evt-10");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-1");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-1");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-11");
                    ("type", `String "mark:added");
                    ("timestamp", `String "2020-03-04T05:06:11.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("type", `String "Annotation");
                                ("id", `String "ann-1");
                                ("motivation", `String "linking");
                                ( "target",
                                  `Assoc [ ("source", `String "res-1") ] );
                                ( "creator",
                                  `Assoc
                                    [
                                      ("@type", `String "Person");
                                      ( "@id",
                                        `String "did:web:example.org:users:ada"
                                      );
                                    ] );
                                ("created", `String "2020-03-04T05:06:30.000Z");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-11");
                    ("type", `String "mark:added");
                    ("timestamp", `String "2020-03-04T05:06:11.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("type", `String "Annotation");
                                ("id", `String "ann-1");
                                ("motivation", `String "linking");
                                ( "target",
                                  `Assoc [ ("source", `String "res-1") ] );
                                ( "creator",
                                  `Assoc
                                    [
                                      ("@type", `String "Person");
                                      ( "@id",
                                        `String "did:web:example.org:users:ada"
                                      );
                                    ] );
                                ("created", `String "2020-03-04T05:06:30.000Z");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                  ];
              ];
            graph =
              {
                resources =
                  [
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-1");
                        ("name", `String "Name of res-1");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-1");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                  ];
                annotations =
                  [
                    `Assoc
                      [
                        ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                        ("type", `String "Annotation");
                        ("id", `String "ann-1");
                        ("motivation", `String "linking");
                        ("target", `Assoc [ ("source", `String "res-1") ]);
                        ( "creator",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:30.000Z");
                      ];
                  ];
                conversations = [];
              };
            applied = [ ("res-1", 2) ];
            refused = None;
          };
          {
            why =
              "an annotation recorded with no creator is refused: the graph \
               makes none up, and the event is taken as nothing, and counted";
            history =
              [
                `Assoc
                  [
                    ("id", `String "evt-12");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-1");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-1");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-13");
                    ("type", `String "mark:added");
                    ("timestamp", `String "2020-03-04T05:06:13.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("type", `String "Annotation");
                                ("id", `String "ann-1");
                                ("motivation", `String "linking");
                                ( "target",
                                  `Assoc [ ("source", `String "res-1") ] );
                                ("created", `String "2020-03-04T05:06:30.000Z");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                  ];
              ];
            graph =
              {
                resources =
                  [
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-1");
                        ("name", `String "Name of res-1");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-1");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                  ];
                annotations = [];
                conversations = [];
              };
            applied = [ ("res-1", 2) ];
            refused = Some 1;
          };
          {
            why =
              "a refused event is refused alone: of three annotations added in \
               one burst, the one with no creator is not applied, the two \
               beside it are, and the resource's log is taken past all three";
            history =
              [
                `Assoc
                  [
                    ("id", `String "evt-14");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-1");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-1");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-15");
                    ("type", `String "mark:added");
                    ("timestamp", `String "2020-03-04T05:06:15.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("type", `String "Annotation");
                                ("id", `String "ann-1");
                                ("motivation", `String "linking");
                                ( "target",
                                  `Assoc [ ("source", `String "res-1") ] );
                                ( "creator",
                                  `Assoc
                                    [
                                      ("@type", `String "Person");
                                      ( "@id",
                                        `String "did:web:example.org:users:ada"
                                      );
                                    ] );
                                ("created", `String "2020-03-04T05:06:30.000Z");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-16");
                    ("type", `String "mark:added");
                    ("timestamp", `String "2020-03-04T05:06:16.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("type", `String "Annotation");
                                ("id", `String "ann-2");
                                ("motivation", `String "linking");
                                ( "target",
                                  `Assoc [ ("source", `String "res-1") ] );
                                ("created", `String "2020-03-04T05:06:30.000Z");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-17");
                    ("type", `String "mark:added");
                    ("timestamp", `String "2020-03-04T05:06:17.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("type", `String "Annotation");
                                ("id", `String "ann-3");
                                ("motivation", `String "linking");
                                ( "target",
                                  `Assoc [ ("source", `String "res-1") ] );
                                ( "creator",
                                  `Assoc
                                    [
                                      ("@type", `String "Person");
                                      ( "@id",
                                        `String "did:web:example.org:users:ada"
                                      );
                                    ] );
                                ("created", `String "2020-03-04T05:06:30.000Z");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 4) ]);
                  ];
              ];
            graph =
              {
                resources =
                  [
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-1");
                        ("name", `String "Name of res-1");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-1");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                  ];
                annotations =
                  [
                    `Assoc
                      [
                        ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                        ("type", `String "Annotation");
                        ("id", `String "ann-1");
                        ("motivation", `String "linking");
                        ("target", `Assoc [ ("source", `String "res-1") ]);
                        ( "creator",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:30.000Z");
                      ];
                    `Assoc
                      [
                        ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                        ("type", `String "Annotation");
                        ("id", `String "ann-3");
                        ("motivation", `String "linking");
                        ("target", `Assoc [ ("source", `String "res-1") ]);
                        ( "creator",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:30.000Z");
                      ];
                  ];
                conversations = [];
              };
            applied = [ ("res-1", 4) ];
            refused = Some 1;
          };
          {
            why =
              "a removed annotation is gone, and removing one that is not \
               there changes nothing";
            history =
              [
                `Assoc
                  [
                    ("id", `String "evt-18");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-1");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-1");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-19");
                    ("type", `String "mark:added");
                    ("timestamp", `String "2020-03-04T05:06:19.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("type", `String "Annotation");
                                ("id", `String "ann-1");
                                ("motivation", `String "linking");
                                ( "target",
                                  `Assoc [ ("source", `String "res-1") ] );
                                ( "creator",
                                  `Assoc
                                    [
                                      ("@type", `String "Person");
                                      ( "@id",
                                        `String "did:web:example.org:users:ada"
                                      );
                                    ] );
                                ("created", `String "2020-03-04T05:06:30.000Z");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-20");
                    ("type", `String "mark:added");
                    ("timestamp", `String "2020-03-04T05:06:20.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("type", `String "Annotation");
                                ("id", `String "ann-2");
                                ("motivation", `String "linking");
                                ( "target",
                                  `Assoc [ ("source", `String "res-1") ] );
                                ( "creator",
                                  `Assoc
                                    [
                                      ("@type", `String "Person");
                                      ( "@id",
                                        `String "did:web:example.org:users:ada"
                                      );
                                    ] );
                                ("created", `String "2020-03-04T05:06:30.000Z");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-21");
                    ("type", `String "mark:removed");
                    ("timestamp", `String "2020-03-04T05:06:21.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ("payload", `Assoc [ ("annotationId", `String "ann-1") ]);
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 4) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-22");
                    ("type", `String "mark:removed");
                    ("timestamp", `String "2020-03-04T05:06:22.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ("payload", `Assoc [ ("annotationId", `String "ann-never") ]);
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 5) ]);
                  ];
              ];
            graph =
              {
                resources =
                  [
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-1");
                        ("name", `String "Name of res-1");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-1");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                  ];
                annotations =
                  [
                    `Assoc
                      [
                        ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                        ("type", `String "Annotation");
                        ("id", `String "ann-2");
                        ("motivation", `String "linking");
                        ("target", `Assoc [ ("source", `String "res-1") ]);
                        ( "creator",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:30.000Z");
                      ];
                  ];
                conversations = [];
              };
            applied = [ ("res-1", 5) ];
            refused = None;
          };
          {
            why =
              "a link added to an annotation's body after it was made is held \
               and read back, and the annotation is dated as changed when the \
               record says the body was. It goes on saying what it was made \
               with, and not what it was changed with";
            history =
              [
                `Assoc
                  [
                    ("id", `String "evt-23");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-1");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-1");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-24");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-2");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-2");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-2");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-25");
                    ("type", `String "mark:added");
                    ("timestamp", `String "2020-03-04T05:06:25.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ( "instrument",
                      `List [ `Assoc [ ("name", `String "Apple Pencil") ] ] );
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("type", `String "Annotation");
                                ("id", `String "ann-1");
                                ("motivation", `String "linking");
                                ( "target",
                                  `Assoc [ ("source", `String "res-1") ] );
                                ( "creator",
                                  `Assoc
                                    [
                                      ("@type", `String "Person");
                                      ( "@id",
                                        `String "did:web:example.org:users:ada"
                                      );
                                    ] );
                                ("created", `String "2020-03-04T05:06:30.000Z");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-26");
                    ("type", `String "mark:body-updated");
                    ("timestamp", `String "2021-06-07T08:09:10.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ( "instrument",
                      `List [ `Assoc [ ("name", `String "gemma3:27b") ] ] );
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "ann-1");
                          ( "operations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("op", `String "add");
                                    ( "item",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-2");
                                          ("purpose", `String "linking");
                                        ] );
                                  ];
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                  ];
              ];
            graph =
              {
                resources =
                  [
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-1");
                        ("name", `String "Name of res-1");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-1");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-2");
                        ("name", `String "Name of res-2");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-2");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                  ];
                annotations =
                  [
                    `Assoc
                      [
                        ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                        ("type", `String "Annotation");
                        ("id", `String "ann-1");
                        ("motivation", `String "linking");
                        ("target", `Assoc [ ("source", `String "res-1") ]);
                        ( "creator",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:30.000Z");
                        ( "body",
                          `List
                            [
                              `Assoc
                                [
                                  ("type", `String "SpecificResource");
                                  ("source", `String "res-2");
                                  ("purpose", `String "linking");
                                ];
                            ] );
                        ("modified", `String "2021-06-07T08:09:10.000Z");
                        ( "instrument",
                          `List [ `Assoc [ ("name", `String "Apple Pencil") ] ]
                        );
                      ];
                  ];
                conversations = [];
              };
            applied = [ ("res-1", 3); ("res-2", 1) ];
            refused = None;
          };
          {
            why =
              "body operations apply in order to what the graph holds: a tag \
               and a link added, then the link removed, leave the tag; the \
               last change dates the annotation";
            history =
              [
                `Assoc
                  [
                    ("id", `String "evt-27");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-1");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-1");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-28");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-2");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-2");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-2");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-29");
                    ("type", `String "mark:added");
                    ("timestamp", `String "2020-03-04T05:06:29.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("type", `String "Annotation");
                                ("id", `String "ann-1");
                                ("motivation", `String "linking");
                                ( "target",
                                  `Assoc [ ("source", `String "res-1") ] );
                                ( "creator",
                                  `Assoc
                                    [
                                      ("@type", `String "Person");
                                      ( "@id",
                                        `String "did:web:example.org:users:ada"
                                      );
                                    ] );
                                ("created", `String "2020-03-04T05:06:30.000Z");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-30");
                    ("type", `String "mark:body-updated");
                    ("timestamp", `String "2021-06-07T08:09:10.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "ann-1");
                          ( "operations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("op", `String "add");
                                    ( "item",
                                      `Assoc
                                        [
                                          ("type", `String "TextualBody");
                                          ("value", `String "Person");
                                          ("purpose", `String "tagging");
                                        ] );
                                  ];
                                `Assoc
                                  [
                                    ("op", `String "add");
                                    ( "item",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-2");
                                          ("purpose", `String "linking");
                                        ] );
                                  ];
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-31");
                    ("type", `String "mark:body-updated");
                    ("timestamp", `String "2021-06-07T08:09:11.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "ann-1");
                          ( "operations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("op", `String "remove");
                                    ( "item",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-2");
                                          ("purpose", `String "linking");
                                        ] );
                                  ];
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 4) ]);
                  ];
              ];
            graph =
              {
                resources =
                  [
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-1");
                        ("name", `String "Name of res-1");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-1");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-2");
                        ("name", `String "Name of res-2");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-2");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                  ];
                annotations =
                  [
                    `Assoc
                      [
                        ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                        ("type", `String "Annotation");
                        ("id", `String "ann-1");
                        ("motivation", `String "linking");
                        ("target", `Assoc [ ("source", `String "res-1") ]);
                        ( "creator",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:30.000Z");
                        ( "body",
                          `List
                            [
                              `Assoc
                                [
                                  ("type", `String "TextualBody");
                                  ("value", `String "Person");
                                  ("purpose", `String "tagging");
                                ];
                            ] );
                        ("modified", `String "2021-06-07T08:09:11.000Z");
                      ];
                  ];
                conversations = [];
              };
            applied = [ ("res-1", 4); ("res-2", 1) ];
            refused = None;
          };
          {
            why =
              "a replaced link is the new one alone; an item added again is \
               there once";
            history =
              [
                `Assoc
                  [
                    ("id", `String "evt-32");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-1");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-1");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-33");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-2");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-2");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-2");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-34");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-3");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-3");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-3");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-35");
                    ("type", `String "mark:added");
                    ("timestamp", `String "2020-03-04T05:06:35.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("type", `String "Annotation");
                                ("id", `String "ann-1");
                                ("motivation", `String "linking");
                                ( "target",
                                  `Assoc [ ("source", `String "res-1") ] );
                                ( "creator",
                                  `Assoc
                                    [
                                      ("@type", `String "Person");
                                      ( "@id",
                                        `String "did:web:example.org:users:ada"
                                      );
                                    ] );
                                ("created", `String "2020-03-04T05:06:30.000Z");
                                ( "body",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("type", `String "TextualBody");
                                          ("value", `String "Person");
                                          ("purpose", `String "tagging");
                                        ];
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-2");
                                          ("purpose", `String "linking");
                                        ];
                                    ] );
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-36");
                    ("type", `String "mark:body-updated");
                    ("timestamp", `String "2021-06-07T08:09:10.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "ann-1");
                          ( "operations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("op", `String "replace");
                                    ( "oldItem",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-2");
                                          ("purpose", `String "linking");
                                        ] );
                                    ( "newItem",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-3");
                                          ("purpose", `String "linking");
                                        ] );
                                  ];
                                `Assoc
                                  [
                                    ("op", `String "add");
                                    ( "item",
                                      `Assoc
                                        [
                                          ("type", `String "TextualBody");
                                          ("value", `String "Person");
                                          ("purpose", `String "tagging");
                                        ] );
                                  ];
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                  ];
              ];
            graph =
              {
                resources =
                  [
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-1");
                        ("name", `String "Name of res-1");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-1");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-2");
                        ("name", `String "Name of res-2");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-2");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-3");
                        ("name", `String "Name of res-3");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-3");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                  ];
                annotations =
                  [
                    `Assoc
                      [
                        ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                        ("type", `String "Annotation");
                        ("id", `String "ann-1");
                        ("motivation", `String "linking");
                        ("target", `Assoc [ ("source", `String "res-1") ]);
                        ( "creator",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:30.000Z");
                        ( "body",
                          `List
                            [
                              `Assoc
                                [
                                  ("type", `String "TextualBody");
                                  ("value", `String "Person");
                                  ("purpose", `String "tagging");
                                ];
                              `Assoc
                                [
                                  ("type", `String "SpecificResource");
                                  ("source", `String "res-3");
                                  ("purpose", `String "linking");
                                ];
                            ] );
                        ("modified", `String "2021-06-07T08:09:10.000Z");
                      ];
                  ];
                conversations = [];
              };
            applied = [ ("res-1", 3); ("res-2", 1); ("res-3", 1) ];
            refused = None;
          };
          {
            why =
              "a reference holds one link: bound to one resource and then to \
               another, it is linked to the second alone, and its tags stay";
            history =
              [
                `Assoc
                  [
                    ("id", `String "evt-53");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-1");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-1");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-54");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-2");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-2");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-2");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-55");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-3");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-3");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-3");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-56");
                    ("type", `String "mark:added");
                    ("timestamp", `String "2020-03-04T05:06:30.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("type", `String "Annotation");
                                ("id", `String "ann-1");
                                ("motivation", `String "linking");
                                ( "target",
                                  `Assoc [ ("source", `String "res-1") ] );
                                ( "creator",
                                  `Assoc
                                    [
                                      ("@type", `String "Person");
                                      ( "@id",
                                        `String "did:web:example.org:users:ada"
                                      );
                                    ] );
                                ("created", `String "2020-03-04T05:06:30.000Z");
                                ( "body",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("type", `String "TextualBody");
                                          ("value", `String "Person");
                                          ("purpose", `String "tagging");
                                        ];
                                    ] );
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-57");
                    ("type", `String "mark:body-updated");
                    ("timestamp", `String "2021-06-07T08:09:10.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "ann-1");
                          ( "operations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("op", `String "add");
                                    ( "item",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-2");
                                          ("purpose", `String "linking");
                                        ] );
                                  ];
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-58");
                    ("type", `String "mark:body-updated");
                    ("timestamp", `String "2021-06-07T08:09:11.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "ann-1");
                          ( "operations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("op", `String "add");
                                    ( "item",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-3");
                                          ("purpose", `String "linking");
                                        ] );
                                  ];
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 4) ]);
                  ];
              ];
            graph =
              {
                resources =
                  [
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-1");
                        ("name", `String "Name of res-1");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-1");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-2");
                        ("name", `String "Name of res-2");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-2");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-3");
                        ("name", `String "Name of res-3");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-3");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                  ];
                annotations =
                  [
                    `Assoc
                      [
                        ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                        ("type", `String "Annotation");
                        ("id", `String "ann-1");
                        ("motivation", `String "linking");
                        ("target", `Assoc [ ("source", `String "res-1") ]);
                        ( "creator",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:30.000Z");
                        ( "body",
                          `List
                            [
                              `Assoc
                                [
                                  ("type", `String "TextualBody");
                                  ("value", `String "Person");
                                  ("purpose", `String "tagging");
                                ];
                              `Assoc
                                [
                                  ("type", `String "SpecificResource");
                                  ("source", `String "res-3");
                                  ("purpose", `String "linking");
                                ];
                            ] );
                        ("modified", `String "2021-06-07T08:09:11.000Z");
                      ];
                  ];
                conversations = [];
              };
            applied = [ ("res-1", 4); ("res-2", 1); ("res-3", 1) ];
            refused = None;
          };
          {
            why =
              "a reference bound to one resource and then to another, and then \
               unbound from the second, links nowhere: the first link is not \
               held beneath the second";
            history =
              [
                `Assoc
                  [
                    ("id", `String "evt-59");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-1");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-1");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-60");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-2");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-2");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-2");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-61");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-3");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-3");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-3");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-62");
                    ("type", `String "mark:added");
                    ("timestamp", `String "2020-03-04T05:06:30.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("type", `String "Annotation");
                                ("id", `String "ann-1");
                                ("motivation", `String "linking");
                                ( "target",
                                  `Assoc [ ("source", `String "res-1") ] );
                                ( "creator",
                                  `Assoc
                                    [
                                      ("@type", `String "Person");
                                      ( "@id",
                                        `String "did:web:example.org:users:ada"
                                      );
                                    ] );
                                ("created", `String "2020-03-04T05:06:30.000Z");
                                ( "body",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("type", `String "TextualBody");
                                          ("value", `String "Person");
                                          ("purpose", `String "tagging");
                                        ];
                                    ] );
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-63");
                    ("type", `String "mark:body-updated");
                    ("timestamp", `String "2021-06-07T08:09:10.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "ann-1");
                          ( "operations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("op", `String "add");
                                    ( "item",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-2");
                                          ("purpose", `String "linking");
                                        ] );
                                  ];
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-64");
                    ("type", `String "mark:body-updated");
                    ("timestamp", `String "2021-06-07T08:09:11.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "ann-1");
                          ( "operations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("op", `String "add");
                                    ( "item",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-3");
                                          ("purpose", `String "linking");
                                        ] );
                                  ];
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 4) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-65");
                    ("type", `String "mark:body-updated");
                    ("timestamp", `String "2021-06-07T08:09:12.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "ann-1");
                          ( "operations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("op", `String "remove");
                                    ( "item",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-3");
                                          ("purpose", `String "linking");
                                        ] );
                                  ];
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 5) ]);
                  ];
              ];
            graph =
              {
                resources =
                  [
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-1");
                        ("name", `String "Name of res-1");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-1");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-2");
                        ("name", `String "Name of res-2");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-2");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-3");
                        ("name", `String "Name of res-3");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-3");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                  ];
                annotations =
                  [
                    `Assoc
                      [
                        ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                        ("type", `String "Annotation");
                        ("id", `String "ann-1");
                        ("motivation", `String "linking");
                        ("target", `Assoc [ ("source", `String "res-1") ]);
                        ( "creator",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:30.000Z");
                        ( "body",
                          `List
                            [
                              `Assoc
                                [
                                  ("type", `String "TextualBody");
                                  ("value", `String "Person");
                                  ("purpose", `String "tagging");
                                ];
                            ] );
                        ("modified", `String "2021-06-07T08:09:12.000Z");
                      ];
                  ];
                conversations = [];
              };
            applied = [ ("res-1", 5); ("res-2", 1); ("res-3", 1) ];
            refused = None;
          };
          {
            why =
              "a link added to a reference made with a link replaces it, so a \
               later removal of the first link finds nothing to remove and the \
               reference stays linked to the second: the history Hypothesis \
               found on images#97 (8837926), where a Weaver that kept nothing \
               applied the record again over the graph it had left and ended \
               with another graph";
            history =
              [
                `Assoc
                  [
                    ("id", `String "evt-66");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:07.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-a");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-a");
                          ("format", `String "text/markdown");
                          ( "contentChecksum",
                            `String
                              "2d2e36128193086cb4ea8080882e15ddce12276e5870f7a4900879b885e504cc"
                          );
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ("entityTypes", `List []);
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-67");
                    ("type", `String "mark:added");
                    ("timestamp", `String "2020-03-04T05:06:07.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-a");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("type", `String "Annotation");
                                ("id", `String "ann-1");
                                ("motivation", `String "linking");
                                ( "target",
                                  `Assoc
                                    [
                                      ("source", `String "res-a");
                                      ( "selector",
                                        `Assoc
                                          [
                                            ("type", `String "TextQuoteSelector");
                                            ("exact", `String "some words");
                                          ] );
                                    ] );
                                ( "creator",
                                  `Assoc
                                    [
                                      ("@type", `String "Person");
                                      ( "@id",
                                        `String "did:web:example.org:users:ada"
                                      );
                                    ] );
                                ("created", `String "2020-03-04T05:06:07.000Z");
                                ( "body",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-a");
                                          ("purpose", `String "linking");
                                        ];
                                    ] );
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-68");
                    ("type", `String "mark:archived");
                    ("timestamp", `String "2020-03-04T05:06:07.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-a");
                    ("version", `Int 1);
                    ("payload", `Assoc []);
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-69");
                    ("type", `String "mark:archived");
                    ("timestamp", `String "2020-03-04T05:06:07.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-a");
                    ("version", `Int 1);
                    ("payload", `Assoc []);
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 4) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-70");
                    ("type", `String "mark:body-updated");
                    ("timestamp", `String "2020-03-05T00:00:05.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-a");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "ann-1");
                          ( "operations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("op", `String "add");
                                    ( "item",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-b");
                                          ("purpose", `String "linking");
                                        ] );
                                  ];
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 5) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-71");
                    ("type", `String "mark:body-updated");
                    ("timestamp", `String "2020-03-05T00:00:06.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-a");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "ann-1");
                          ( "operations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("op", `String "remove");
                                    ( "item",
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-a");
                                          ("purpose", `String "linking");
                                        ] );
                                  ];
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 6) ]);
                  ];
              ];
            graph =
              {
                resources =
                  [
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-a");
                        ("name", `String "Name of res-a");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ( "checksum",
                                    `String
                                      "2d2e36128193086cb4ea8080882e15ddce12276e5870f7a4900879b885e504cc"
                                  );
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool true);
                        ("dateCreated", `String "2020-03-04T05:06:07.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                  ];
                annotations =
                  [
                    `Assoc
                      [
                        ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                        ("type", `String "Annotation");
                        ("id", `String "ann-1");
                        ("motivation", `String "linking");
                        ( "target",
                          `Assoc
                            [
                              ("source", `String "res-a");
                              ( "selector",
                                `Assoc
                                  [
                                    ("type", `String "TextQuoteSelector");
                                    ("exact", `String "some words");
                                  ] );
                            ] );
                        ( "creator",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:07.000Z");
                        ( "body",
                          `List
                            [
                              `Assoc
                                [
                                  ("type", `String "SpecificResource");
                                  ("source", `String "res-b");
                                  ("purpose", `String "linking");
                                ];
                            ] );
                        ("modified", `String "2020-03-05T00:00:06.000Z");
                      ];
                  ];
                conversations = [];
              };
            applied = [ ("res-a", 6) ];
            refused = None;
          };
          {
            why =
              "a comment's text added to a body is not the graph's to hold: \
               the body is as it was, and the annotation is still dated as \
               changed";
            history =
              [
                `Assoc
                  [
                    ("id", `String "evt-37");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-1");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-1");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-38");
                    ("type", `String "mark:added");
                    ("timestamp", `String "2020-03-04T05:06:38.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("type", `String "Annotation");
                                ("id", `String "ann-1");
                                ("motivation", `String "commenting");
                                ( "target",
                                  `Assoc [ ("source", `String "res-1") ] );
                                ( "creator",
                                  `Assoc
                                    [
                                      ("@type", `String "Person");
                                      ( "@id",
                                        `String "did:web:example.org:users:ada"
                                      );
                                    ] );
                                ("created", `String "2020-03-04T05:06:30.000Z");
                                ( "body",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("type", `String "TextualBody");
                                          ("value", `String "Person");
                                          ("purpose", `String "tagging");
                                        ];
                                    ] );
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-39");
                    ("type", `String "mark:body-updated");
                    ("timestamp", `String "2021-06-07T08:09:10.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "ann-1");
                          ( "operations",
                            `List
                              [
                                `Assoc
                                  [
                                    ("op", `String "add");
                                    ( "item",
                                      `Assoc
                                        [
                                          ("type", `String "TextualBody");
                                          ("value", `String "A note");
                                          ("purpose", `String "commenting");
                                        ] );
                                  ];
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                  ];
              ];
            graph =
              {
                resources =
                  [
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-1");
                        ("name", `String "Name of res-1");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-1");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                  ];
                annotations =
                  [
                    `Assoc
                      [
                        ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                        ("type", `String "Annotation");
                        ("id", `String "ann-1");
                        ("motivation", `String "commenting");
                        ("target", `Assoc [ ("source", `String "res-1") ]);
                        ( "creator",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:30.000Z");
                        ( "body",
                          `List
                            [
                              `Assoc
                                [
                                  ("type", `String "TextualBody");
                                  ("value", `String "Person");
                                  ("purpose", `String "tagging");
                                ];
                            ] );
                        ("modified", `String "2021-06-07T08:09:10.000Z");
                      ];
                  ];
                conversations = [];
              };
            applied = [ ("res-1", 3) ];
            refused = None;
          };
          {
            why =
              "a resource's entity tags are a set: one added twice is there \
               once, and one removed is gone";
            history =
              [
                `Assoc
                  [
                    ("id", `String "evt-40");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-1");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-1");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ("entityTypes", `List [ `String "Place" ]);
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-41");
                    ("type", `String "mark:entity-tag-added");
                    ("timestamp", `String "2020-03-04T05:06:41.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ("payload", `Assoc [ ("entityType", `String "County") ]);
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-42");
                    ("type", `String "mark:entity-tag-added");
                    ("timestamp", `String "2020-03-04T05:06:42.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ("payload", `Assoc [ ("entityType", `String "County") ]);
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-43");
                    ("type", `String "mark:entity-tag-added");
                    ("timestamp", `String "2020-03-04T05:06:43.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ("payload", `Assoc [ ("entityType", `String "Seat") ]);
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 4) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-44");
                    ("type", `String "mark:entity-tag-removed");
                    ("timestamp", `String "2020-03-04T05:06:44.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ("payload", `Assoc [ ("entityType", `String "Place") ]);
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 5) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-45");
                    ("type", `String "mark:entity-tag-removed");
                    ("timestamp", `String "2020-03-04T05:06:45.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ("payload", `Assoc [ ("entityType", `String "Never") ]);
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 6) ]);
                  ];
              ];
            graph =
              {
                resources =
                  [
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-1");
                        ("name", `String "Name of res-1");
                        ( "entityTypes",
                          `List [ `String "County"; `String "Seat" ] );
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-1");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                  ];
                annotations = [];
                conversations = [];
              };
            applied = [ ("res-1", 6) ];
            refused = None;
          };
          {
            why =
              "events of different resources reach the graph in no fixed \
               order: a link applied before the resource it points at ends as \
               the same graph";
            history =
              [
                `Assoc
                  [
                    ("id", `String "evt-48");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-1");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-1");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-49");
                    ("type", `String "mark:added");
                    ("timestamp", `String "2020-03-04T05:06:49.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("type", `String "Annotation");
                                ("id", `String "ann-1");
                                ("motivation", `String "linking");
                                ( "target",
                                  `Assoc [ ("source", `String "res-1") ] );
                                ( "creator",
                                  `Assoc
                                    [
                                      ("@type", `String "Person");
                                      ( "@id",
                                        `String "did:web:example.org:users:ada"
                                      );
                                    ] );
                                ("created", `String "2020-03-04T05:06:30.000Z");
                                ( "body",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-2");
                                          ("purpose", `String "linking");
                                        ];
                                    ] );
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-50");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-2");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-2");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-2");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
              ];
            graph =
              {
                resources =
                  [
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-1");
                        ("name", `String "Name of res-1");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-1");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-2");
                        ("name", `String "Name of res-2");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-2");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                  ];
                annotations =
                  [
                    `Assoc
                      [
                        ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                        ("type", `String "Annotation");
                        ("id", `String "ann-1");
                        ("motivation", `String "linking");
                        ("target", `Assoc [ ("source", `String "res-1") ]);
                        ( "creator",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:30.000Z");
                        ( "body",
                          `List
                            [
                              `Assoc
                                [
                                  ("type", `String "SpecificResource");
                                  ("source", `String "res-2");
                                  ("purpose", `String "linking");
                                ];
                            ] );
                      ];
                  ];
                conversations = [];
              };
            applied = [ ("res-1", 2); ("res-2", 1) ];
            refused = None;
          };
          {
            why =
              "a link to a resource the graph is never given is still the \
               annotation's link, and its target is no resource of the graph's";
            history =
              [
                `Assoc
                  [
                    ("id", `String "evt-51");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:01.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Name of res-1");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:res-1");
                          ( "generator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "creator",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                          ( "wasAttributedTo",
                            `Assoc
                              [
                                ("@type", `String "Person");
                                ("@id", `String "did:web:example.org:users:ada");
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
                `Assoc
                  [
                    ("id", `String "evt-52");
                    ("type", `String "mark:added");
                    ("timestamp", `String "2020-03-04T05:06:52.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-1");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("type", `String "Annotation");
                                ("id", `String "ann-1");
                                ("motivation", `String "linking");
                                ( "target",
                                  `Assoc [ ("source", `String "res-1") ] );
                                ( "creator",
                                  `Assoc
                                    [
                                      ("@type", `String "Person");
                                      ( "@id",
                                        `String "did:web:example.org:users:ada"
                                      );
                                    ] );
                                ("created", `String "2020-03-04T05:06:30.000Z");
                                ( "body",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("type", `String "SpecificResource");
                                          ("source", `String "res-absent");
                                          ("purpose", `String "linking");
                                        ];
                                    ] );
                              ] );
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                  ];
              ];
            graph =
              {
                resources =
                  [
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-1");
                        ("name", `String "Name of res-1");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:res-1");
                                  ("rel", `String "display");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:01.000Z");
                        ( "wasAttributedTo",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                      ];
                  ];
                annotations =
                  [
                    `Assoc
                      [
                        ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                        ("type", `String "Annotation");
                        ("id", `String "ann-1");
                        ("motivation", `String "linking");
                        ("target", `Assoc [ ("source", `String "res-1") ]);
                        ( "creator",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:30.000Z");
                        ( "body",
                          `List
                            [
                              `Assoc
                                [
                                  ("type", `String "SpecificResource");
                                  ("source", `String "res-absent");
                                  ("purpose", `String "linking");
                                ];
                            ] );
                      ];
                  ];
                conversations = [];
              };
            applied = [ ("res-1", 2) ];
            refused = None;
          };
          {
            why =
              "a conversation is in the graph as its log records it, dated \
               when its first turn was: each turn after the one it names, two \
               after one as two branches, with its message, which need not \
               have reached the graph; and each text a model was given, once \
               however many runs were given it. What a run called, how it \
               ended and what the conversation is named are the record's to \
               answer, and not the graph's";
            history =
              [
                turn 1 "t-1" ~says:"res-asked";
                run 2 "r-1" ~answers:"t-1" ~given:[ "res-text"; "res-tools" ];
                recorded 3 "conversation:tools-called"
                  [
                    ("runId", `String "r-1");
                    ( "calls",
                      `List
                        [
                          `Assoc
                            [
                              ("callId", `String "k-1");
                              ("tool", `String "browse_resource");
                              ("arguments", `Assoc [ ("id", `String "res-1") ]);
                            ];
                        ] );
                  ];
                turn 4 "t-2" ~after:"t-1" ~run:"r-1" ~says:"res-answered";
                run 5 "r-2" ~answers:"t-1" ~given:[ "res-text" ];
                turn 6 "t-3" ~after:"t-1" ~run:"r-2" ~says:"res-otherwise";
                recorded 7 "mark:conversation-named"
                  [ ("name", `String "Of rivers") ];
              ];
            graph =
              {
                resources = [];
                annotations = [];
                conversations =
                  [
                    {
                      conversation_id = "c-1";
                      created = "2020-03-04T05:06:01.000Z";
                      turns =
                        [
                          held "t-1" ~says:"res-asked";
                          held "t-2" ~after:"t-1" ~says:"res-answered";
                          held "t-3" ~after:"t-1" ~says:"res-otherwise";
                        ];
                      given = [ "res-text"; "res-tools" ];
                    };
                  ];
              };
            applied = [];
            refused = None;
          };
          {
            why =
              "a turn that reaches the graph before the resource that is its \
               message ends the same: the resource is held once its own event \
               is taken, and says what it was made as";
            history =
              [
                turn 1 "t-1" ~says:"res-asked";
                `Assoc
                  [
                    ("id", `String "evt-9");
                    ("type", `String "yield:created");
                    ("timestamp", `String "2020-03-04T05:06:00.000Z");
                    ("userId", `String "did:web:example.org:users:ada");
                    ("resourceId", `String "res-asked");
                    ("version", `Int 1);
                    ( "payload",
                      `Assoc
                        [
                          ("name", `String "Which rivers meet here?");
                          ("format", `String "text/markdown");
                          ("contentChecksum", `String "sha256:abc");
                          ("madeAs", `String "message");
                          ("creator", asking);
                          ("generator", asking);
                          ("wasAttributedTo", `List [ asking ]);
                          ("storageUri", `String "file:///kb/res-asked");
                        ] );
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                  ];
              ];
            graph =
              {
                resources =
                  [
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "res-asked");
                        ("name", `String "Which rivers meet here?");
                        ("entityTypes", `List []);
                        ( "representations",
                          `List
                            [
                              `Assoc
                                [
                                  ("mediaType", `String "text/markdown");
                                  ("checksum", `String "sha256:abc");
                                  ("rel", `String "display");
                                  ("storageUri", `String "file:///kb/res-asked");
                                ];
                            ] );
                        ("archived", `Bool false);
                        ("dateCreated", `String "2020-03-04T05:06:00.000Z");
                        ("wasAttributedTo", `List [ asking ]);
                        ("madeAs", `String "message");
                      ];
                  ];
                annotations = [];
                conversations =
                  [
                    {
                      conversation_id = "c-1";
                      created = "2020-03-04T05:06:01.000Z";
                      turns = [ held "t-1" ~says:"res-asked" ];
                      given = [];
                    };
                  ];
              };
            applied = [ ("res-asked", 1) ];
            refused = None;
          };
          {
            why =
              "an event of a conversation delivered again is applied once, \
               whether at once or after later ones";
            history =
              [
                turn 1 "t-1" ~says:"res-asked";
                turn 1 "t-1" ~says:"res-asked";
                turn 2 "t-2" ~after:"t-1" ~says:"res-answered";
                turn 1 "t-1" ~says:"res-asked";
              ];
            graph =
              {
                resources = [];
                annotations = [];
                conversations =
                  [
                    {
                      conversation_id = "c-1";
                      created = "2020-03-04T05:06:01.000Z";
                      turns =
                        [
                          held "t-1" ~says:"res-asked";
                          held "t-2" ~after:"t-1" ~says:"res-answered";
                        ];
                      given = [];
                    };
                  ];
              };
            applied = [];
            refused = None;
          };
        ];
    }
