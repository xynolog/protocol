(* Lean writes this (lean/WriteCases.lean), and nobody else does. *)

open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Archivist_lean_event_rule_cases

let v =
  Author.table "archivist" "lean-event-rule-cases" ~stamp
    {
      comment =
        "More of what archivist/event-rule-cases.json has, which Lean writes \
         of the event rules (ARCHIVIST.md § What each event changes). Each \
         case is here for a way to be wrong that no case by hand notices, and \
         `why` says which. `axioms` names what of Lean's would be wrong.";
      cases =
        [
          {
            why =
              "something else comes of isSoftware, at `name :: rest`, with \
               `name = \"users\"` always so, or of isSoftware, at `name :: \
               rest`, with `name = \"agents\"` always so";
            axioms = [ "Xynolog.isSoftware" ];
            events =
              [
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000001001");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "contentChecksum",
                            `String
                              "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                          );
                          ( "creator",
                            `Assoc
                              [
                                ( "@id",
                                  `String
                                    "did:web:kestrel-harbour.example:users:ada"
                                );
                                ("@type", `String "Person");
                              ] );
                          ("format", `String "text/markdown");
                          ( "generator",
                            `Assoc
                              [
                                ( "@id",
                                  `String
                                    "did:web:kestrel-harbour.example:users:ada"
                                );
                                ("@type", `String "Person");
                              ] );
                          ("name", `String "Nets");
                          ( "wasAttributedTo",
                            `List
                              [
                                `Assoc
                                  [
                                    ( "@id",
                                      `String
                                        "did:web:kestrel-harbour.example:users:ada"
                                    );
                                    ("@type", `String "Person");
                                  ];
                              ] );
                        ] );
                    ("resourceId", `String "by-lean-1");
                    ("timestamp", `String "2026-03-03T09:01:00.000Z");
                    ("type", `String "yield:created");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000001002");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "representation",
                            `Assoc
                              [
                                ( "contentChecksum",
                                  `String
                                    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                                );
                                ( "mediaType",
                                  `String
                                    "application/vnd.xynolog.anchored-text+json"
                                );
                                ("rel", `String "anchored-text");
                              ] );
                        ] );
                    ("resourceId", `String "by-lean-1");
                    ("timestamp", `String "2026-03-03T09:02:00.000Z");
                    ("type", `String "yield:representation-added");
                    ( "userId",
                      `String
                        "did:web:kestrel-harbour.example:agents:reader:reader"
                    );
                    ("version", `Int 1);
                  ];
              ];
            comes_to =
              View
                {
                  view =
                    `Assoc
                      [
                        ( "annotations",
                          `Assoc
                            [
                              ("annotations", `List []);
                              ("resourceId", `String "by-lean-1");
                              ("updatedAt", `String "2026-03-03T09:02:00.000Z");
                              ("version", `Int 2);
                            ] );
                        ("lastSequence", `Int 2);
                        ( "resource",
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "by-lean-1");
                              ("archived", `Bool false);
                              ("dateCreated", `String "2026-03-03T09:01:00.000Z");
                              ("entityTypes", `List []);
                              ( "generator",
                                `Assoc
                                  [
                                    ( "@id",
                                      `String
                                        "did:web:kestrel-harbour.example:users:ada"
                                    );
                                    ("@type", `String "Person");
                                  ] );
                              ("name", `String "Nets");
                              ( "representations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ( "checksum",
                                          `String
                                            "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                                        );
                                        ("mediaType", `String "text/markdown");
                                        ("rel", `String "display");
                                      ];
                                    `Assoc
                                      [
                                        ( "contentChecksum",
                                          `String
                                            "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                                        );
                                        ( "created",
                                          `String "2026-03-03T09:02:00.000Z" );
                                        ( "generator",
                                          `Assoc
                                            [
                                              ( "@id",
                                                `String
                                                  "did:web:kestrel-harbour.example:agents:reader:reader"
                                              );
                                              ("@type", `String "Software");
                                            ] );
                                        ( "mediaType",
                                          `String
                                            "application/vnd.xynolog.anchored-text+json"
                                        );
                                        ("rel", `String "anchored-text");
                                      ];
                                  ] );
                              ( "wasAttributedTo",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ( "@id",
                                          `String
                                            "did:web:kestrel-harbour.example:users:ada"
                                        );
                                        ("@type", `String "Person");
                                      ];
                                  ] );
                            ] );
                      ];
                };
          };
          {
            why =
              "something else comes of AnnotationBody.same, at \
               `.specificResource asked, .specificResource item`, with \
               `asked.source = item.source` never so, or of \
               AnnotationBody.same, at `.specificResource asked, \
               .specificResource item`, with `asked.purpose = item.purpose` \
               never so";
            axioms = [ "Xynolog.AnnotationBody.same" ];
            events =
              [
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000002001");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "contentChecksum",
                            `String
                              "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                          );
                          ( "creator",
                            `Assoc
                              [
                                ( "@id",
                                  `String
                                    "did:web:kestrel-harbour.example:users:ada"
                                );
                                ("@type", `String "Person");
                              ] );
                          ("format", `String "text/markdown");
                          ( "generator",
                            `Assoc
                              [
                                ( "@id",
                                  `String
                                    "did:web:kestrel-harbour.example:users:ada"
                                );
                                ("@type", `String "Person");
                              ] );
                          ("name", `String "A page");
                          ( "wasAttributedTo",
                            `List
                              [
                                `Assoc
                                  [
                                    ( "@id",
                                      `String
                                        "did:web:kestrel-harbour.example:users:ada"
                                    );
                                    ("@type", `String "Person");
                                  ];
                              ] );
                        ] );
                    ("resourceId", `String "by-lean-2");
                    ("timestamp", `String "2026-03-03T09:01:00.000Z");
                    ("type", `String "yield:created");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000002002");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("created", `String "2026-03-03T09:02:00.000Z");
                                ("id", `String "body-less-1");
                                ("motivation", `String "linking");
                                ("target", `String "body-less");
                                ("type", `String "Annotation");
                              ] );
                        ] );
                    ("resourceId", `String "by-lean-2");
                    ("timestamp", `String "2026-03-03T09:02:00.000Z");
                    ("type", `String "mark:added");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000002003");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "body-less-1");
                          ( "operations",
                            `List
                              [
                                `Assoc
                                  [
                                    ( "item",
                                      `Assoc
                                        [
                                          ("purpose", `String "linking");
                                          ("source", `String "question");
                                          ("type", `String "SpecificResource");
                                        ] );
                                    ("op", `String "add");
                                  ];
                                `Assoc
                                  [
                                    ( "item",
                                      `Assoc
                                        [
                                          ("purpose", `String "linking");
                                          ("source", `String "question");
                                          ("type", `String "SpecificResource");
                                        ] );
                                    ("op", `String "remove");
                                  ];
                              ] );
                        ] );
                    ("resourceId", `String "by-lean-2");
                    ("timestamp", `String "2026-03-03T09:03:00.000Z");
                    ("type", `String "mark:body-updated");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
              ];
            comes_to =
              View
                {
                  view =
                    `Assoc
                      [
                        ( "annotations",
                          `Assoc
                            [
                              ( "annotations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ( "@context",
                                          `String
                                            "http://www.w3.org/ns/anno.jsonld"
                                        );
                                        ( "created",
                                          `String "2026-03-03T09:02:00.000Z" );
                                        ("id", `String "body-less-1");
                                        ( "modified",
                                          `String "2026-03-03T09:03:00.000Z" );
                                        ("motivation", `String "linking");
                                        ("target", `String "body-less");
                                        ("type", `String "Annotation");
                                      ];
                                  ] );
                              ("resourceId", `String "by-lean-2");
                              ("updatedAt", `String "2026-03-03T09:03:00.000Z");
                              ("version", `Int 3);
                            ] );
                        ("lastSequence", `Int 3);
                        ( "resource",
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "by-lean-2");
                              ("archived", `Bool false);
                              ("dateCreated", `String "2026-03-03T09:01:00.000Z");
                              ("entityTypes", `List []);
                              ( "generator",
                                `Assoc
                                  [
                                    ( "@id",
                                      `String
                                        "did:web:kestrel-harbour.example:users:ada"
                                    );
                                    ("@type", `String "Person");
                                  ] );
                              ("name", `String "A page");
                              ( "representations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ( "checksum",
                                          `String
                                            "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                                        );
                                        ("mediaType", `String "text/markdown");
                                        ("rel", `String "display");
                                      ];
                                  ] );
                              ( "wasAttributedTo",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ( "@id",
                                          `String
                                            "did:web:kestrel-harbour.example:users:ada"
                                        );
                                        ("@type", `String "Person");
                                      ];
                                  ] );
                            ] );
                      ];
                };
          };
          {
            why =
              "something else comes of AnnotationBody.same, at \
               `.specificResource asked, .specificResource item`, with \
               `asked.purpose = none` always so, or of AnnotationBody.same, at \
               `.specificResource asked, .specificResource item`, with \
               `asked.purpose = item.purpose` always so";
            axioms = [ "Xynolog.AnnotationBody.same" ];
            events =
              [
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000003001");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "contentChecksum",
                            `String
                              "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                          );
                          ( "creator",
                            `Assoc
                              [
                                ( "@id",
                                  `String
                                    "did:web:kestrel-harbour.example:users:ada"
                                );
                                ("@type", `String "Person");
                              ] );
                          ("format", `String "text/markdown");
                          ( "generator",
                            `Assoc
                              [
                                ( "@id",
                                  `String
                                    "did:web:kestrel-harbour.example:users:ada"
                                );
                                ("@type", `String "Person");
                              ] );
                          ("name", `String "A page");
                          ( "wasAttributedTo",
                            `List
                              [
                                `Assoc
                                  [
                                    ( "@id",
                                      `String
                                        "did:web:kestrel-harbour.example:users:ada"
                                    );
                                    ("@type", `String "Person");
                                  ];
                              ] );
                        ] );
                    ("resourceId", `String "by-lean-3");
                    ("timestamp", `String "2026-03-03T09:01:00.000Z");
                    ("type", `String "yield:created");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000003002");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("created", `String "2026-03-03T09:02:00.000Z");
                                ("id", `String "body-less-1");
                                ("motivation", `String "linking");
                                ("target", `String "body-less");
                                ("type", `String "Annotation");
                              ] );
                        ] );
                    ("resourceId", `String "by-lean-3");
                    ("timestamp", `String "2026-03-03T09:02:00.000Z");
                    ("type", `String "mark:added");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000003003");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "body-less-1");
                          ( "operations",
                            `List
                              [
                                `Assoc
                                  [
                                    ( "item",
                                      `Assoc
                                        [
                                          ("source", `String "question");
                                          ("type", `String "SpecificResource");
                                        ] );
                                    ("op", `String "add");
                                  ];
                                `Assoc
                                  [
                                    ( "item",
                                      `Assoc
                                        [
                                          ("purpose", `String "linking");
                                          ("source", `String "question");
                                          ("type", `String "SpecificResource");
                                        ] );
                                    ("op", `String "add");
                                  ];
                              ] );
                        ] );
                    ("resourceId", `String "by-lean-3");
                    ("timestamp", `String "2026-03-03T09:03:00.000Z");
                    ("type", `String "mark:body-updated");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
              ];
            comes_to =
              View
                {
                  view =
                    `Assoc
                      [
                        ( "annotations",
                          `Assoc
                            [
                              ( "annotations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ( "@context",
                                          `String
                                            "http://www.w3.org/ns/anno.jsonld"
                                        );
                                        ( "body",
                                          `List
                                            [
                                              `Assoc
                                                [
                                                  ("purpose", `String "linking");
                                                  ("source", `String "question");
                                                  ( "type",
                                                    `String "SpecificResource"
                                                  );
                                                ];
                                            ] );
                                        ( "created",
                                          `String "2026-03-03T09:02:00.000Z" );
                                        ("id", `String "body-less-1");
                                        ( "modified",
                                          `String "2026-03-03T09:03:00.000Z" );
                                        ("motivation", `String "linking");
                                        ("target", `String "body-less");
                                        ("type", `String "Annotation");
                                      ];
                                  ] );
                              ("resourceId", `String "by-lean-3");
                              ("updatedAt", `String "2026-03-03T09:03:00.000Z");
                              ("version", `Int 3);
                            ] );
                        ("lastSequence", `Int 3);
                        ( "resource",
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "by-lean-3");
                              ("archived", `Bool false);
                              ("dateCreated", `String "2026-03-03T09:01:00.000Z");
                              ("entityTypes", `List []);
                              ( "generator",
                                `Assoc
                                  [
                                    ( "@id",
                                      `String
                                        "did:web:kestrel-harbour.example:users:ada"
                                    );
                                    ("@type", `String "Person");
                                  ] );
                              ("name", `String "A page");
                              ( "representations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ( "checksum",
                                          `String
                                            "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                                        );
                                        ("mediaType", `String "text/markdown");
                                        ("rel", `String "display");
                                      ];
                                  ] );
                              ( "wasAttributedTo",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ( "@id",
                                          `String
                                            "did:web:kestrel-harbour.example:users:ada"
                                        );
                                        ("@type", `String "Person");
                                      ];
                                  ] );
                            ] );
                      ];
                };
          };
          {
            why =
              "something else comes of List.keepFirst with `key a = none` \
               never so";
            axioms = [ "List.keepFirst" ];
            events =
              [
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000004001");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "contentChecksum",
                            `String
                              "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                          );
                          ( "creator",
                            `Assoc
                              [
                                ( "@id",
                                  `String
                                    "did:web:kestrel-harbour.example:users:ada"
                                );
                                ("@type", `String "Person");
                              ] );
                          ("format", `String "text/markdown");
                          ( "generator",
                            `Assoc
                              [
                                ( "@id",
                                  `String
                                    "did:web:kestrel-harbour.example:users:ada"
                                );
                                ("@type", `String "Person");
                              ] );
                          ("name", `String "Tides");
                          ( "wasAttributedTo",
                            `List
                              [
                                `Assoc
                                  [
                                    ( "@id",
                                      `String
                                        "did:web:kestrel-harbour.example:users:ada"
                                    );
                                    ("@type", `String "Person");
                                  ];
                              ] );
                        ] );
                    ("resourceId", `String "by-lean-4");
                    ("timestamp", `String "2026-03-03T09:01:00.000Z");
                    ("type", `String "yield:created");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000004002");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "representation",
                            `Assoc [ ("mediaType", `String "text/plain") ] );
                        ] );
                    ("resourceId", `String "by-lean-4");
                    ("timestamp", `String "2026-03-03T09:02:00.000Z");
                    ("type", `String "yield:representation-added");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:bea" );
                    ("version", `Int 1);
                  ];
              ];
            comes_to =
              View
                {
                  view =
                    `Assoc
                      [
                        ( "annotations",
                          `Assoc
                            [
                              ("annotations", `List []);
                              ("resourceId", `String "by-lean-4");
                              ("updatedAt", `String "2026-03-03T09:02:00.000Z");
                              ("version", `Int 2);
                            ] );
                        ("lastSequence", `Int 2);
                        ( "resource",
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "by-lean-4");
                              ("archived", `Bool false);
                              ("dateCreated", `String "2026-03-03T09:01:00.000Z");
                              ("entityTypes", `List []);
                              ( "generator",
                                `Assoc
                                  [
                                    ( "@id",
                                      `String
                                        "did:web:kestrel-harbour.example:users:ada"
                                    );
                                    ("@type", `String "Person");
                                  ] );
                              ("name", `String "Tides");
                              ( "representations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ( "checksum",
                                          `String
                                            "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                                        );
                                        ("mediaType", `String "text/markdown");
                                        ("rel", `String "display");
                                      ];
                                  ] );
                              ( "wasAttributedTo",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ( "@id",
                                          `String
                                            "did:web:kestrel-harbour.example:users:ada"
                                        );
                                        ("@type", `String "Person");
                                      ];
                                  ] );
                            ] );
                      ];
                };
          };
          {
            why =
              "something else comes of place without `guard (uri.startsWith \
               \"file://\")`";
            axioms = [ "Xynolog.place" ];
            events =
              [
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000005001");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "contentChecksum",
                            `String
                              "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                          );
                          ( "creator",
                            `Assoc
                              [
                                ( "@id",
                                  `String
                                    "did:web:kestrel-harbour.example:users:ada"
                                );
                                ("@type", `String "Person");
                              ] );
                          ("format", `String "text/markdown");
                          ( "generator",
                            `Assoc
                              [
                                ( "@id",
                                  `String
                                    "did:web:kestrel-harbour.example:users:ada"
                                );
                                ("@type", `String "Person");
                              ] );
                          ("name", `String "Winds");
                          ("storageUri", `String "https://winds/winds.md");
                          ( "wasAttributedTo",
                            `List
                              [
                                `Assoc
                                  [
                                    ( "@id",
                                      `String
                                        "did:web:kestrel-harbour.example:users:ada"
                                    );
                                    ("@type", `String "Person");
                                  ];
                              ] );
                        ] );
                    ("resourceId", `String "by-lean-5");
                    ("timestamp", `String "2026-03-03T09:01:00.000Z");
                    ("type", `String "yield:created");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000005002");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("fromUri", `String "file:///winds//./winds.md");
                          ("toUri", `String "file://winds/winds-moved.md");
                        ] );
                    ("resourceId", `String "by-lean-5");
                    ("timestamp", `String "2026-03-03T09:02:00.000Z");
                    ("type", `String "yield:moved");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
              ];
            comes_to =
              View
                {
                  view =
                    `Assoc
                      [
                        ( "annotations",
                          `Assoc
                            [
                              ("annotations", `List []);
                              ("resourceId", `String "by-lean-5");
                              ("updatedAt", `String "2026-03-03T09:02:00.000Z");
                              ("version", `Int 2);
                            ] );
                        ("lastSequence", `Int 2);
                        ( "resource",
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "by-lean-5");
                              ("archived", `Bool false);
                              ("dateCreated", `String "2026-03-03T09:01:00.000Z");
                              ( "dateModified",
                                `String "2026-03-03T09:02:00.000Z" );
                              ("entityTypes", `List []);
                              ( "generator",
                                `Assoc
                                  [
                                    ( "@id",
                                      `String
                                        "did:web:kestrel-harbour.example:users:ada"
                                    );
                                    ("@type", `String "Person");
                                  ] );
                              ("name", `String "Winds");
                              ( "representations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ( "checksum",
                                          `String
                                            "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                                        );
                                        ("mediaType", `String "text/markdown");
                                        ("rel", `String "display");
                                        ( "storageUri",
                                          `String "https://winds/winds.md" );
                                      ];
                                  ] );
                              ( "wasAttributedTo",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ( "@id",
                                          `String
                                            "did:web:kestrel-harbour.example:users:ada"
                                        );
                                        ("@type", `String "Person");
                                      ];
                                  ] );
                            ] );
                      ];
                };
          };
          {
            why =
              "something else comes of Resource.changeResource, at \
               `.yieldRepresentationRemoved p`, with `·.checksum = p.checksum` \
               always so";
            axioms = [ "Xynolog.Resource.changeResource" ];
            events =
              [
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000006001");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "contentChecksum",
                            `String
                              "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                          );
                          ( "creator",
                            `Assoc
                              [
                                ( "@id",
                                  `String
                                    "did:web:kestrel-harbour.example:users:ada"
                                );
                                ("@type", `String "Person");
                              ] );
                          ("format", `String "text/markdown");
                          ( "generator",
                            `Assoc
                              [
                                ( "@id",
                                  `String
                                    "did:web:kestrel-harbour.example:users:ada"
                                );
                                ("@type", `String "Person");
                              ] );
                          ("name", `String "Fogs");
                          ( "wasAttributedTo",
                            `List
                              [
                                `Assoc
                                  [
                                    ( "@id",
                                      `String
                                        "did:web:kestrel-harbour.example:users:ada"
                                    );
                                    ("@type", `String "Person");
                                  ];
                              ] );
                        ] );
                    ("resourceId", `String "by-lean-6");
                    ("timestamp", `String "2026-03-03T09:01:00.000Z");
                    ("type", `String "yield:created");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000006002");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "representation",
                            `Assoc
                              [
                                ( "contentChecksum",
                                  `String
                                    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                                );
                                ( "mediaType",
                                  `String
                                    "application/vnd.xynolog.anchored-text+json"
                                );
                                ("rel", `String "anchored-text");
                              ] );
                        ] );
                    ("resourceId", `String "by-lean-6");
                    ("timestamp", `String "2026-03-03T09:02:00.000Z");
                    ("type", `String "yield:representation-added");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000006003");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "checksum",
                            `String
                              "5e9dba65d47354b79db0d467684a37e5961ee41dad374a4a94dd5ac574e7f6a3"
                          );
                        ] );
                    ("resourceId", `String "by-lean-6");
                    ("timestamp", `String "2026-03-03T09:03:00.000Z");
                    ("type", `String "yield:representation-removed");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:bea" );
                    ("version", `Int 1);
                  ];
              ];
            comes_to =
              View
                {
                  view =
                    `Assoc
                      [
                        ( "annotations",
                          `Assoc
                            [
                              ("annotations", `List []);
                              ("resourceId", `String "by-lean-6");
                              ("updatedAt", `String "2026-03-03T09:03:00.000Z");
                              ("version", `Int 3);
                            ] );
                        ("lastSequence", `Int 3);
                        ( "resource",
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "by-lean-6");
                              ("archived", `Bool false);
                              ("dateCreated", `String "2026-03-03T09:01:00.000Z");
                              ("entityTypes", `List []);
                              ( "generator",
                                `Assoc
                                  [
                                    ( "@id",
                                      `String
                                        "did:web:kestrel-harbour.example:users:ada"
                                    );
                                    ("@type", `String "Person");
                                  ] );
                              ("name", `String "Fogs");
                              ( "representations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ( "checksum",
                                          `String
                                            "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                                        );
                                        ("mediaType", `String "text/markdown");
                                        ("rel", `String "display");
                                      ];
                                    `Assoc
                                      [
                                        ( "contentChecksum",
                                          `String
                                            "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                                        );
                                        ( "created",
                                          `String "2026-03-03T09:02:00.000Z" );
                                        ( "generator",
                                          `Assoc
                                            [
                                              ( "@id",
                                                `String
                                                  "did:web:kestrel-harbour.example:users:ada"
                                              );
                                              ("@type", `String "Person");
                                            ] );
                                        ( "mediaType",
                                          `String
                                            "application/vnd.xynolog.anchored-text+json"
                                        );
                                        ("rel", `String "anchored-text");
                                      ];
                                  ] );
                              ( "wasAttributedTo",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ( "@id",
                                          `String
                                            "did:web:kestrel-harbour.example:users:ada"
                                        );
                                        ("@type", `String "Person");
                                      ];
                                  ] );
                            ] );
                      ];
                };
          };
          {
            why =
              "something else comes of editOne, at `.bodyOperationAdd { item, \
               .. }`, with `item.isSpecific` always so";
            axioms = [ "Xynolog.editOne" ];
            events =
              [
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000007001");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "contentChecksum",
                            `String
                              "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                          );
                          ( "creator",
                            `Assoc
                              [
                                ( "@id",
                                  `String
                                    "did:web:kestrel-harbour.example:users:ada"
                                );
                                ("@type", `String "Person");
                              ] );
                          ("format", `String "text/markdown");
                          ( "generator",
                            `Assoc
                              [
                                ( "@id",
                                  `String
                                    "did:web:kestrel-harbour.example:users:ada"
                                );
                                ("@type", `String "Person");
                              ] );
                          ("name", `String "A page");
                          ( "wasAttributedTo",
                            `List
                              [
                                `Assoc
                                  [
                                    ( "@id",
                                      `String
                                        "did:web:kestrel-harbour.example:users:ada"
                                    );
                                    ("@type", `String "Person");
                                  ];
                              ] );
                        ] );
                    ("resourceId", `String "by-lean-7");
                    ("timestamp", `String "2026-03-03T09:01:00.000Z");
                    ("type", `String "yield:created");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000007002");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ( "body",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("source", `String "copied");
                                          ("type", `String "SpecificResource");
                                        ];
                                    ] );
                                ("created", `String "2026-03-03T09:02:00.000Z");
                                ("id", `String "body-same-1");
                                ("motivation", `String "linking");
                                ("target", `String "body-same");
                                ("type", `String "Annotation");
                              ] );
                        ] );
                    ("resourceId", `String "by-lean-7");
                    ("timestamp", `String "2026-03-03T09:02:00.000Z");
                    ("type", `String "mark:added");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000007003");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "body-same-1");
                          ( "operations",
                            `List
                              [
                                `Assoc
                                  [
                                    ( "item",
                                      `Assoc
                                        [
                                          ("type", `String "TextualBody");
                                          ("value", `String "Person");
                                        ] );
                                    ("op", `String "add");
                                  ];
                              ] );
                        ] );
                    ("resourceId", `String "by-lean-7");
                    ("timestamp", `String "2026-03-03T09:03:00.000Z");
                    ("type", `String "mark:body-updated");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
              ];
            comes_to =
              View
                {
                  view =
                    `Assoc
                      [
                        ( "annotations",
                          `Assoc
                            [
                              ( "annotations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ( "@context",
                                          `String
                                            "http://www.w3.org/ns/anno.jsonld"
                                        );
                                        ( "body",
                                          `List
                                            [
                                              `Assoc
                                                [
                                                  ("source", `String "copied");
                                                  ( "type",
                                                    `String "SpecificResource"
                                                  );
                                                ];
                                              `Assoc
                                                [
                                                  ("type", `String "TextualBody");
                                                  ("value", `String "Person");
                                                ];
                                            ] );
                                        ( "created",
                                          `String "2026-03-03T09:02:00.000Z" );
                                        ("id", `String "body-same-1");
                                        ( "modified",
                                          `String "2026-03-03T09:03:00.000Z" );
                                        ("motivation", `String "linking");
                                        ("target", `String "body-same");
                                        ("type", `String "Annotation");
                                      ];
                                  ] );
                              ("resourceId", `String "by-lean-7");
                              ("updatedAt", `String "2026-03-03T09:03:00.000Z");
                              ("version", `Int 3);
                            ] );
                        ("lastSequence", `Int 3);
                        ( "resource",
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "by-lean-7");
                              ("archived", `Bool false);
                              ("dateCreated", `String "2026-03-03T09:01:00.000Z");
                              ("entityTypes", `List []);
                              ( "generator",
                                `Assoc
                                  [
                                    ( "@id",
                                      `String
                                        "did:web:kestrel-harbour.example:users:ada"
                                    );
                                    ("@type", `String "Person");
                                  ] );
                              ("name", `String "A page");
                              ( "representations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ( "checksum",
                                          `String
                                            "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                                        );
                                        ("mediaType", `String "text/markdown");
                                        ("rel", `String "display");
                                      ];
                                  ] );
                              ( "wasAttributedTo",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ( "@id",
                                          `String
                                            "did:web:kestrel-harbour.example:users:ada"
                                        );
                                        ("@type", `String "Person");
                                      ];
                                  ] );
                            ] );
                      ];
                };
          };
          {
            why =
              "something else comes of Conversation.changeConversation, at \
               `.conversationToolsCalled p`, with `run.steps ++ [added]` the \
               other way round";
            axioms = [ "Xynolog.Conversation.changeConversation" ];
            events =
              [
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000008001");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("conversationId", `String "by-lean-8");
                          ( "message",
                            `Assoc
                              [
                                ( "contentChecksum",
                                  `String
                                    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                                );
                                ("resourceId", `String "question");
                              ] );
                          ("turnId", `String "q");
                        ] );
                    ("timestamp", `String "2026-03-03T09:01:00.000Z");
                    ("type", `String "yield:turn-added");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000008002");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("answersTurnId", `String "q");
                          ("conversationId", `String "by-lean-8");
                          ("given", `List []);
                          ("runId", `String "r");
                          ("shownFromTurnId", `String "q");
                        ] );
                    ("timestamp", `String "2026-03-03T09:02:00.000Z");
                    ("type", `String "conversation:run-started");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000008003");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "calls",
                            `List
                              [
                                `Assoc
                                  [
                                    ("arguments", `Assoc []);
                                    ("callId", `String "c-2");
                                    ("tool", `String "browse_resource");
                                  ];
                              ] );
                          ("conversationId", `String "by-lean-8");
                          ("runId", `String "r");
                        ] );
                    ("timestamp", `String "2026-03-03T09:03:00.000Z");
                    ("type", `String "conversation:tools-called");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000008004");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 4) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "calls",
                            `List
                              [
                                `Assoc
                                  [
                                    ("arguments", `Assoc []);
                                    ("callId", `String "c");
                                    ("tool", `String "browse_resource");
                                  ];
                              ] );
                          ("conversationId", `String "by-lean-8");
                          ("runId", `String "r");
                        ] );
                    ("timestamp", `String "2026-03-03T09:04:00.000Z");
                    ("type", `String "conversation:tools-called");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
              ];
            comes_to =
              Conversation
                {
                  conversation =
                    `Assoc
                      [
                        ("conversationId", `String "by-lean-8");
                        ( "runs",
                          `List
                            [
                              `Assoc
                                [
                                  ("answersTurnId", `String "q");
                                  ( "by",
                                    `Assoc
                                      [
                                        ( "@id",
                                          `String
                                            "did:web:kestrel-harbour.example:users:ada"
                                        );
                                        ("@type", `String "Person");
                                      ] );
                                  ("given", `List []);
                                  ("runId", `String "r");
                                  ("shownFromTurnId", `String "q");
                                  ("started", `String "2026-03-03T09:02:00.000Z");
                                  ("state", `String "open");
                                ];
                            ] );
                        ("title", `String "What is a kestrel?");
                        ( "turns",
                          `List
                            [
                              `Assoc
                                [
                                  ("added", `String "2026-03-03T09:01:00.000Z");
                                  ( "by",
                                    `Assoc
                                      [
                                        ( "@id",
                                          `String
                                            "did:web:kestrel-harbour.example:users:ada"
                                        );
                                        ("@type", `String "Person");
                                      ] );
                                  ( "message",
                                    `Assoc
                                      [
                                        ( "contentChecksum",
                                          `String
                                            "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                                        );
                                        ("resourceId", `String "question");
                                      ] );
                                  ("turnId", `String "q");
                                ];
                            ] );
                      ];
                  runs =
                    [
                      `Assoc
                        [
                          ("conversationId", `String "by-lean-8");
                          ( "run",
                            `Assoc
                              [
                                ("answersTurnId", `String "q");
                                ( "by",
                                  `Assoc
                                    [
                                      ( "@id",
                                        `String
                                          "did:web:kestrel-harbour.example:users:ada"
                                      );
                                      ("@type", `String "Person");
                                    ] );
                                ("given", `List []);
                                ("runId", `String "r");
                                ("shownFromTurnId", `String "q");
                                ("started", `String "2026-03-03T09:02:00.000Z");
                                ("state", `String "open");
                              ] );
                          ( "steps",
                            `List
                              [
                                `Assoc
                                  [
                                    ( "by",
                                      `Assoc
                                        [
                                          ( "@id",
                                            `String
                                              "did:web:kestrel-harbour.example:users:ada"
                                          );
                                          ("@type", `String "Person");
                                        ] );
                                    ( "called",
                                      `String "2026-03-03T09:03:00.000Z" );
                                    ( "calls",
                                      `List
                                        [
                                          `Assoc
                                            [
                                              ("arguments", `Assoc []);
                                              ("callId", `String "c-2");
                                              ("tool", `String "browse_resource");
                                            ];
                                        ] );
                                  ];
                                `Assoc
                                  [
                                    ( "by",
                                      `Assoc
                                        [
                                          ( "@id",
                                            `String
                                              "did:web:kestrel-harbour.example:users:ada"
                                          );
                                          ("@type", `String "Person");
                                        ] );
                                    ( "called",
                                      `String "2026-03-03T09:04:00.000Z" );
                                    ( "calls",
                                      `List
                                        [
                                          `Assoc
                                            [
                                              ("arguments", `Assoc []);
                                              ("callId", `String "c");
                                              ("tool", `String "browse_resource");
                                            ];
                                        ] );
                                  ];
                              ] );
                        ];
                    ];
                };
          };
          {
            why =
              "something else comes of AnnotationBody.same, at \
               `.specificResource asked, .specificResource item`, with \
               `asked.purpose = none` never so";
            axioms = [ "Xynolog.AnnotationBody.same" ];
            events =
              [
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000009001");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "contentChecksum",
                            `String
                              "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                          );
                          ( "creator",
                            `Assoc
                              [
                                ( "@id",
                                  `String
                                    "did:web:kestrel-harbour.example:users:ada"
                                );
                                ("@type", `String "Person");
                              ] );
                          ("format", `String "text/markdown");
                          ( "generator",
                            `Assoc
                              [
                                ( "@id",
                                  `String
                                    "did:web:kestrel-harbour.example:users:ada"
                                );
                                ("@type", `String "Person");
                              ] );
                          ("name", `String "A page");
                          ( "wasAttributedTo",
                            `List
                              [
                                `Assoc
                                  [
                                    ( "@id",
                                      `String
                                        "did:web:kestrel-harbour.example:users:ada"
                                    );
                                    ("@type", `String "Person");
                                  ];
                              ] );
                        ] );
                    ("resourceId", `String "by-lean-9");
                    ("timestamp", `String "2026-03-03T09:01:00.000Z");
                    ("type", `String "yield:created");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000009002");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc
                              [
                                ( "@context",
                                  `String "http://www.w3.org/ns/anno.jsonld" );
                                ("created", `String "2026-03-03T09:02:00.000Z");
                                ("id", `String "body-less-1");
                                ("motivation", `String "linking");
                                ("target", `String "body-less");
                                ("type", `String "Annotation");
                              ] );
                        ] );
                    ("resourceId", `String "by-lean-9");
                    ("timestamp", `String "2026-03-03T09:02:00.000Z");
                    ("type", `String "mark:added");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000009003");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "body-less-1");
                          ( "operations",
                            `List
                              [
                                `Assoc
                                  [
                                    ( "item",
                                      `Assoc
                                        [
                                          ("purpose", `String "linking");
                                          ("source", `String "question");
                                          ("type", `String "SpecificResource");
                                        ] );
                                    ("op", `String "add");
                                  ];
                                `Assoc
                                  [
                                    ( "item",
                                      `Assoc
                                        [
                                          ("source", `String "question");
                                          ("type", `String "SpecificResource");
                                        ] );
                                    ("op", `String "remove");
                                  ];
                              ] );
                        ] );
                    ("resourceId", `String "by-lean-9");
                    ("timestamp", `String "2026-03-03T09:03:00.000Z");
                    ("type", `String "mark:body-updated");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
              ];
            comes_to =
              View
                {
                  view =
                    `Assoc
                      [
                        ( "annotations",
                          `Assoc
                            [
                              ( "annotations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ( "@context",
                                          `String
                                            "http://www.w3.org/ns/anno.jsonld"
                                        );
                                        ( "created",
                                          `String "2026-03-03T09:02:00.000Z" );
                                        ("id", `String "body-less-1");
                                        ( "modified",
                                          `String "2026-03-03T09:03:00.000Z" );
                                        ("motivation", `String "linking");
                                        ("target", `String "body-less");
                                        ("type", `String "Annotation");
                                      ];
                                  ] );
                              ("resourceId", `String "by-lean-9");
                              ("updatedAt", `String "2026-03-03T09:03:00.000Z");
                              ("version", `Int 3);
                            ] );
                        ("lastSequence", `Int 3);
                        ( "resource",
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "by-lean-9");
                              ("archived", `Bool false);
                              ("dateCreated", `String "2026-03-03T09:01:00.000Z");
                              ("entityTypes", `List []);
                              ( "generator",
                                `Assoc
                                  [
                                    ( "@id",
                                      `String
                                        "did:web:kestrel-harbour.example:users:ada"
                                    );
                                    ("@type", `String "Person");
                                  ] );
                              ("name", `String "A page");
                              ( "representations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ( "checksum",
                                          `String
                                            "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                                        );
                                        ("mediaType", `String "text/markdown");
                                        ("rel", `String "display");
                                      ];
                                  ] );
                              ( "wasAttributedTo",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ( "@id",
                                          `String
                                            "did:web:kestrel-harbour.example:users:ada"
                                        );
                                        ("@type", `String "Person");
                                      ];
                                  ] );
                            ] );
                      ];
                };
          };
          {
            why =
              "something else comes of Resource.showText with `·.rel = some \
               .display` always so";
            axioms = [ "Xynolog.Resource.showText" ];
            events =
              [
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000010001");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "representation",
                            `Assoc
                              [
                                ( "checksum",
                                  `String
                                    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                                );
                                ("mediaType", `String "text/plain");
                              ] );
                        ] );
                    ("resourceId", `String "by-lean-10");
                    ("timestamp", `String "2026-03-03T09:01:00.000Z");
                    ("type", `String "yield:representation-added");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000010002");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "representation",
                            `Assoc
                              [
                                ( "contentChecksum",
                                  `String
                                    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                                );
                                ( "mediaType",
                                  `String
                                    "application/vnd.xynolog.anchored-text+json"
                                );
                                ("rel", `String "anchored-text");
                              ] );
                        ] );
                    ("resourceId", `String "by-lean-10");
                    ("timestamp", `String "2026-03-03T09:02:00.000Z");
                    ("type", `String "yield:representation-added");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
              ];
            comes_to =
              View
                {
                  view =
                    `Assoc
                      [
                        ( "annotations",
                          `Assoc
                            [
                              ("annotations", `List []);
                              ("resourceId", `String "by-lean-10");
                              ("updatedAt", `String "2026-03-03T09:02:00.000Z");
                              ("version", `Int 2);
                            ] );
                        ("lastSequence", `Int 2);
                        ( "resource",
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "by-lean-10");
                              ("archived", `Bool false);
                              ("entityTypes", `List []);
                              ("name", `String "");
                              ( "representations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ( "checksum",
                                          `String
                                            "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
                                        );
                                        ( "created",
                                          `String "2026-03-03T09:01:00.000Z" );
                                        ( "generator",
                                          `Assoc
                                            [
                                              ( "@id",
                                                `String
                                                  "did:web:kestrel-harbour.example:users:ada"
                                              );
                                              ("@type", `String "Person");
                                            ] );
                                        ("mediaType", `String "text/plain");
                                      ];
                                  ] );
                            ] );
                      ];
                };
          };
        ];
    }
