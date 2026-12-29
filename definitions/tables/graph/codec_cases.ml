open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Graph_codec_cases

let v =
  Author.table "graph" "codec-cases" ~stamp
    {
      comment =
        "What the graph holds of an annotation, a resource, a conversation and \
         a turn, as every implementation of the graph's codecs must say it. \
         Every implementation of them runs every case, and one that only reads \
         a graph runs the parts a reader has; an implementation in another \
         language runs the same file. A store keeps its own dialect (a map set \
         on a node, a chain of properties, a list kept as a JSON string); what \
         is stored, what each stored thing is called, which are required and \
         what is refused are stated here, once. Each case has one of seven \
         parts. `annotationStored`: an annotation as the record gives it; the \
         `properties` of its row that are plain strings; the properties that \
         are JSON, each given under `json` as the value the stored string must \
         parse to (a serializer is free in its spacing and its key order); its \
         `tags`, which are edges and not properties, as a set; the resource it \
         `linksTo`, where the reference edge goes; and what the graph `holds`, \
         which is what reading the row back answers. `annotationRead`: a row's \
         `properties` (JSON ones as the strings a store holds) and its `tags` \
         in whatever order a store answers them, and the `annotation` read. \
         `annotationUpdated`: the `current` annotation as the graph holds it, \
         the `updates`, and the `annotation` the update leaves; a store writes \
         that annotation whole. `resourceStored` and `resourceRead` say the \
         same of a resource. `conversationStored` and `turnStored` say the \
         `properties` of the row of each, all of them plain strings; what a \
         turn comes after and what its message is are relationships, and no \
         property. Where an implementation must refuse, the part has \
         `refused`: a word the refusal names (the missing field, or the \
         resource an update tried to move to). An annotation or a resource a \
         case gives is as a read answers it, with each agent named; the \
         graph's side of every case holds that agent without the name. Text \
         here is carried and never counted, so a character outside the basic \
         plane is in the table to be carried as itself. Add a case here before \
         changing an implementation.";
      cases =
        [
          {
            why =
              "a highlight is its row and nothing else: no link, no tags, and \
               the quoted text pulled out beside the selector. Who it is by is \
               stored as who, without a name: an agent's name is its \
               profile's, which a read joins on and which can change";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored =
              Some
                {
                  annotation =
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
                                    ("prefix", `String "Chief ");
                                    ("suffix", `String " led");
                                  ] );
                            ] );
                        ( "creator",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                              ("name", `String "Ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:07.000Z");
                      ];
                  properties =
                    {
                      id = "ann-1";
                      resource_id = "res-1";
                      type_ = "TextualBody";
                      motivation = Highlighting;
                      created = "2020-03-04T05:06:07.000Z";
                      modified = None;
                      exact = Some "Black Hawk";
                      source = None;
                    };
                  json =
                    {
                      creator =
                        `Assoc
                          [
                            ("@type", `String "Person");
                            ("@id", `String "did:web:example.org:users:ada");
                          ];
                      selector =
                        Some
                          (`Assoc
                             [
                               ("type", `String "TextQuoteSelector");
                               ("exact", `String "Black Hawk");
                               ("prefix", `String "Chief ");
                               ("suffix", `String " led");
                             ]);
                      generator = None;
                      instrument = None;
                    };
                  tags = [];
                  links_to = None;
                  holds =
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
                                    ("prefix", `String "Chief ");
                                    ("suffix", `String " led");
                                  ] );
                            ] );
                        ( "creator",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:07.000Z");
                      ];
                };
            annotation_read = None;
            annotation_updated = None;
            resource_stored = None;
            resource_read = None;
          };
          {
            why =
              "a link to a resource is the `source` property, which is also \
               where the reference edge goes; a target that is a whole \
               resource stores no selector at all";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored =
              Some
                {
                  annotation =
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
                              ("name", `String "Ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:07.000Z");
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
                  properties =
                    {
                      id = "ann-1";
                      resource_id = "res-1";
                      type_ = "SpecificResource";
                      motivation = Linking;
                      created = "2020-03-04T05:06:07.000Z";
                      modified = None;
                      exact = None;
                      source = Some "res-2";
                    };
                  json =
                    {
                      creator =
                        `Assoc
                          [
                            ("@type", `String "Person");
                            ("@id", `String "did:web:example.org:users:ada");
                          ];
                      selector = None;
                      generator = None;
                      instrument = None;
                    };
                  tags = [];
                  links_to = Some "res-2";
                  holds =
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
                        ("created", `String "2020-03-04T05:06:07.000Z");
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
                };
            annotation_read = None;
            annotation_updated = None;
            resource_stored = None;
            resource_read = None;
          };
          {
            why =
              "the passage a link names is the record's to keep: its body's \
               `selector` is not stored, and what the row gives back links to \
               the resource alone";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored =
              Some
                {
                  annotation =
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
                              ("name", `String "Ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:07.000Z");
                        ( "body",
                          `List
                            [
                              `Assoc
                                [
                                  ("type", `String "SpecificResource");
                                  ("source", `String "res-2");
                                  ("purpose", `String "linking");
                                  ( "selector",
                                    `Assoc
                                      [
                                        ("type", `String "TextQuoteSelector");
                                        ("exact", `String "Charles Babbage");
                                      ] );
                                ];
                            ] );
                      ];
                  properties =
                    {
                      id = "ann-1";
                      resource_id = "res-1";
                      type_ = "SpecificResource";
                      motivation = Linking;
                      created = "2020-03-04T05:06:07.000Z";
                      modified = None;
                      exact = None;
                      source = Some "res-2";
                    };
                  json =
                    {
                      creator =
                        `Assoc
                          [
                            ("@type", `String "Person");
                            ("@id", `String "did:web:example.org:users:ada");
                          ];
                      selector = None;
                      generator = None;
                      instrument = None;
                    };
                  tags = [];
                  links_to = Some "res-2";
                  holds =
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
                        ("created", `String "2020-03-04T05:06:07.000Z");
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
                };
            annotation_read = None;
            annotation_updated = None;
            resource_stored = None;
            resource_read = None;
          };
          {
            why =
              "entity tags are edges, not properties, and are held in one \
               order whatever order they were written in: sorted, then the \
               link";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored =
              Some
                {
                  annotation =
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
                              ("name", `String "Ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:07.000Z");
                        ( "body",
                          `List
                            [
                              `Assoc
                                [
                                  ("type", `String "TextualBody");
                                  ("value", `String "Place");
                                  ("purpose", `String "tagging");
                                ];
                              `Assoc
                                [
                                  ("type", `String "SpecificResource");
                                  ("source", `String "res-2");
                                  ("purpose", `String "linking");
                                ];
                              `Assoc
                                [
                                  ("type", `String "TextualBody");
                                  ("value", `String "Person");
                                  ("purpose", `String "tagging");
                                ];
                            ] );
                      ];
                  properties =
                    {
                      id = "ann-1";
                      resource_id = "res-1";
                      type_ = "SpecificResource";
                      motivation = Linking;
                      created = "2020-03-04T05:06:07.000Z";
                      modified = None;
                      exact = None;
                      source = Some "res-2";
                    };
                  json =
                    {
                      creator =
                        `Assoc
                          [
                            ("@type", `String "Person");
                            ("@id", `String "did:web:example.org:users:ada");
                          ];
                      selector = None;
                      generator = None;
                      instrument = None;
                    };
                  tags = [ "Person"; "Place" ];
                  links_to = Some "res-2";
                  holds =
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
                        ("created", `String "2020-03-04T05:06:07.000Z");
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
                                  ("type", `String "TextualBody");
                                  ("value", `String "Place");
                                  ("purpose", `String "tagging");
                                ];
                              `Assoc
                                [
                                  ("type", `String "SpecificResource");
                                  ("source", `String "res-2");
                                  ("purpose", `String "linking");
                                ];
                            ] );
                      ];
                };
            annotation_read = None;
            annotation_updated = None;
            resource_stored = None;
            resource_read = None;
          };
          {
            why =
              "the graph holds what its queries need and no more: an \
               annotation's attribution and a comment's text are the views' to \
               keep";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored =
              Some
                {
                  annotation =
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
                              ("name", `String "Ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:07.000Z");
                        ( "wasAttributedTo",
                          `List
                            [
                              `Assoc
                                [
                                  ("@type", `String "Person");
                                  ( "@id",
                                    `String "did:web:example.org:users:ada" );
                                  ("name", `String "Ada");
                                ];
                              `Assoc
                                [
                                  ("@type", `String "Software");
                                  ( "@id",
                                    `String
                                      "did:web:example.org:agents:xynolog-worker"
                                  );
                                  ("name", `String "Xynolog Worker");
                                ];
                            ] );
                        ( "body",
                          `List
                            [
                              `Assoc
                                [
                                  ("type", `String "TextualBody");
                                  ("value", `String "A note on the passage");
                                  ("purpose", `String "commenting");
                                ];
                            ] );
                      ];
                  properties =
                    {
                      id = "ann-1";
                      resource_id = "res-1";
                      type_ = "SpecificResource";
                      motivation = Commenting;
                      created = "2020-03-04T05:06:07.000Z";
                      modified = None;
                      exact = None;
                      source = None;
                    };
                  json =
                    {
                      creator =
                        `Assoc
                          [
                            ("@type", `String "Person");
                            ("@id", `String "did:web:example.org:users:ada");
                          ];
                      selector = None;
                      generator = None;
                      instrument = None;
                    };
                  tags = [];
                  links_to = None;
                  holds =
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
                        ("created", `String "2020-03-04T05:06:07.000Z");
                      ];
                };
            annotation_read = None;
            annotation_updated = None;
            resource_stored = None;
            resource_read = None;
          };
          {
            why =
              "when it was changed, who made it and what they made it with are \
               carried; a body that is one item and not a list is read as that \
               one item";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored =
              Some
                {
                  annotation =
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
                              ("name", `String "Ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:07.000Z");
                        ( "body",
                          `Assoc
                            [
                              ("type", `String "SpecificResource");
                              ("source", `String "res-2");
                              ("purpose", `String "linking");
                            ] );
                        ("modified", `String "2021-01-02T03:04:05.000Z");
                        ( "generator",
                          `Assoc
                            [
                              ("@type", `String "Software");
                              ( "@id",
                                `String
                                  "did:web:example.org:agents:xynolog-worker" );
                              ("name", `String "Xynolog Worker");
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
                  properties =
                    {
                      id = "ann-1";
                      resource_id = "res-1";
                      type_ = "SpecificResource";
                      motivation = Linking;
                      created = "2020-03-04T05:06:07.000Z";
                      modified = Some "2021-01-02T03:04:05.000Z";
                      exact = None;
                      source = Some "res-2";
                    };
                  json =
                    {
                      creator =
                        `Assoc
                          [
                            ("@type", `String "Person");
                            ("@id", `String "did:web:example.org:users:ada");
                          ];
                      selector = None;
                      generator =
                        Some
                          (`Assoc
                             [
                               ("@type", `String "Software");
                               ( "@id",
                                 `String
                                   "did:web:example.org:agents:xynolog-worker"
                               );
                             ]);
                      instrument =
                        Some
                          [
                            {
                              name = "gemma3:27b";
                              provider = Some "ollama";
                              version = None;
                              settings =
                                Some (`Assoc [ ("temperature", `Int 0) ]);
                            };
                          ];
                    };
                  tags = [];
                  links_to = Some "res-2";
                  holds =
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
                        ("created", `String "2020-03-04T05:06:07.000Z");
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
                        ("modified", `String "2021-01-02T03:04:05.000Z");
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
                };
            annotation_read = None;
            annotation_updated = None;
            resource_stored = None;
            resource_read = None;
          };
          {
            why =
              "a selector is carried as given, a list of selectors as a list, \
               and a character outside the basic plane as itself: the codec \
               counts nothing";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored =
              Some
                {
                  annotation =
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
                                `List
                                  [
                                    `Assoc
                                      [
                                        ("type", `String "TextPositionSelector");
                                        ("start", `Int 3);
                                        ("end", `Int 5);
                                      ];
                                    `Assoc
                                      [
                                        ("type", `String "TextQuoteSelector");
                                        ("exact", `String "𝒜x");
                                      ];
                                  ] );
                            ] );
                        ( "creator",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                              ("name", `String "Ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:07.000Z");
                      ];
                  properties =
                    {
                      id = "ann-1";
                      resource_id = "res-1";
                      type_ = "TextualBody";
                      motivation = Highlighting;
                      created = "2020-03-04T05:06:07.000Z";
                      modified = None;
                      exact = Some "𝒜x";
                      source = None;
                    };
                  json =
                    {
                      creator =
                        `Assoc
                          [
                            ("@type", `String "Person");
                            ("@id", `String "did:web:example.org:users:ada");
                          ];
                      selector =
                        Some
                          (`List
                             [
                               `Assoc
                                 [
                                   ("type", `String "TextPositionSelector");
                                   ("start", `Int 3);
                                   ("end", `Int 5);
                                 ];
                               `Assoc
                                 [
                                   ("type", `String "TextQuoteSelector");
                                   ("exact", `String "𝒜x");
                                 ];
                             ]);
                      generator = None;
                      instrument = None;
                    };
                  tags = [];
                  links_to = None;
                  holds =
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
                                `List
                                  [
                                    `Assoc
                                      [
                                        ("type", `String "TextPositionSelector");
                                        ("start", `Int 3);
                                        ("end", `Int 5);
                                      ];
                                    `Assoc
                                      [
                                        ("type", `String "TextQuoteSelector");
                                        ("exact", `String "𝒜x");
                                      ];
                                  ] );
                            ] );
                        ( "creator",
                          `Assoc
                            [
                              ("@type", `String "Person");
                              ("@id", `String "did:web:example.org:users:ada");
                            ] );
                        ("created", `String "2020-03-04T05:06:07.000Z");
                      ];
                };
            annotation_read = None;
            annotation_updated = None;
            resource_stored = None;
            resource_read = None;
          };
          {
            why =
              "a row and its tag edges are read as the annotation: tags first, \
               in the one order, then the link";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read =
              Some
                (Read
                   {
                     properties =
                       {
                         id = Some "ann-1";
                         resource_id = Some "res-1";
                         type_ = "SpecificResource";
                         motivation = Some Linking;
                         created = Some "2020-03-04T05:06:07.000Z";
                         modified = None;
                         source = Some "res-2";
                         exact = Some "Black Hawk";
                         selector =
                           Some
                             "{\"type\": \"TextQuoteSelector\", \"exact\": \
                              \"Black Hawk\", \"prefix\": \"Chief \", \
                              \"suffix\": \" led\"}";
                         creator =
                           Some
                             "{\"@type\": \"Person\", \"@id\": \
                              \"did:web:example.org:users:ada\"}";
                         generator = None;
                         instrument = None;
                       };
                     tags = [ "Place"; "Person" ];
                     annotation =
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
                                 ("source", `String "res-1");
                                 ( "selector",
                                   `Assoc
                                     [
                                       ("type", `String "TextQuoteSelector");
                                       ("exact", `String "Black Hawk");
                                       ("prefix", `String "Chief ");
                                       ("suffix", `String " led");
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
                                     ("type", `String "TextualBody");
                                     ("value", `String "Person");
                                     ("purpose", `String "tagging");
                                   ];
                                 `Assoc
                                   [
                                     ("type", `String "TextualBody");
                                     ("value", `String "Place");
                                     ("purpose", `String "tagging");
                                   ];
                                 `Assoc
                                   [
                                     ("type", `String "SpecificResource");
                                     ("source", `String "res-2");
                                     ("purpose", `String "linking");
                                   ];
                               ] );
                         ];
                   });
            annotation_updated = None;
            resource_stored = None;
            resource_read = None;
          };
          {
            why =
              "a row that says when it was changed, who made it and what with \
               is read as the annotation that says so";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read =
              Some
                (Read
                   {
                     properties =
                       {
                         id = Some "ann-1";
                         resource_id = Some "res-1";
                         type_ = "TextualBody";
                         motivation = Some Highlighting;
                         created = Some "2020-03-04T05:06:07.000Z";
                         modified = Some "2020-03-05T06:07:08.000Z";
                         source = None;
                         exact = None;
                         selector = None;
                         creator =
                           Some
                             "{\"@type\": \"Person\", \"@id\": \
                              \"did:web:example.org:users:ada\"}";
                         generator =
                           Some
                             "{\"@type\": \"Software\", \"@id\": \
                              \"did:web:example.org:agents:xynolog-worker\"}";
                         instrument =
                           Some
                             "[{\"name\": \"gemma3:27b\", \"provider\": \
                              \"ollama\", \"settings\": {\"temperature\": 0}}]";
                       };
                     tags = [];
                     annotation =
                       `Assoc
                         [
                           ( "@context",
                             `String "http://www.w3.org/ns/anno.jsonld" );
                           ("type", `String "Annotation");
                           ("id", `String "ann-1");
                           ("motivation", `String "highlighting");
                           ("target", `Assoc [ ("source", `String "res-1") ]);
                           ( "creator",
                             `Assoc
                               [
                                 ("@type", `String "Person");
                                 ("@id", `String "did:web:example.org:users:ada");
                               ] );
                           ( "generator",
                             `Assoc
                               [
                                 ("@type", `String "Software");
                                 ( "@id",
                                   `String
                                     "did:web:example.org:agents:xynolog-worker"
                                 );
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
                           ("created", `String "2020-03-04T05:06:07.000Z");
                           ("modified", `String "2020-03-05T06:07:08.000Z");
                         ];
                   });
            annotation_updated = None;
            resource_stored = None;
            resource_read = None;
          };
          {
            why = "a tag edge with no name is no tag";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read =
              Some
                (Read
                   {
                     properties =
                       {
                         id = Some "ann-1";
                         resource_id = Some "res-1";
                         type_ = "SpecificResource";
                         motivation = Some Linking;
                         created = Some "2020-03-04T05:06:07.000Z";
                         modified = None;
                         source = None;
                         exact = None;
                         selector = None;
                         creator =
                           Some
                             "{\"@type\": \"Person\", \"@id\": \
                              \"did:web:example.org:users:ada\"}";
                         generator = None;
                         instrument = None;
                       };
                     tags = [ ""; "Person" ];
                     annotation =
                       `Assoc
                         [
                           ( "@context",
                             `String "http://www.w3.org/ns/anno.jsonld" );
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
                           ("created", `String "2020-03-04T05:06:07.000Z");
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
                         ];
                   });
            annotation_updated = None;
            resource_stored = None;
            resource_read = None;
          };
          {
            why =
              "a row with no id is refused, by that name: a required field is \
               never given a value the row does not hold";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read =
              Some
                (Refused
                   {
                     properties =
                       {
                         id = None;
                         resource_id = Some "res-1";
                         type_ = "SpecificResource";
                         motivation = Some Linking;
                         created = Some "2020-03-04T05:06:07.000Z";
                         modified = None;
                         source = None;
                         exact = None;
                         selector = None;
                         creator =
                           Some
                             "{\"@type\": \"Person\", \"@id\": \
                              \"did:web:example.org:users:ada\"}";
                         generator = None;
                         instrument = None;
                       };
                     tags = [];
                     refused = "id";
                   });
            annotation_updated = None;
            resource_stored = None;
            resource_read = None;
          };
          {
            why =
              "a row with no resourceId is refused, by that name: a required \
               field is never given a value the row does not hold";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read =
              Some
                (Refused
                   {
                     properties =
                       {
                         id = Some "ann-1";
                         resource_id = None;
                         type_ = "SpecificResource";
                         motivation = Some Linking;
                         created = Some "2020-03-04T05:06:07.000Z";
                         modified = None;
                         source = None;
                         exact = None;
                         selector = None;
                         creator =
                           Some
                             "{\"@type\": \"Person\", \"@id\": \
                              \"did:web:example.org:users:ada\"}";
                         generator = None;
                         instrument = None;
                       };
                     tags = [];
                     refused = "resourceId";
                   });
            annotation_updated = None;
            resource_stored = None;
            resource_read = None;
          };
          {
            why =
              "a row with no creator is refused, by that name: a required \
               field is never given a value the row does not hold";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read =
              Some
                (Refused
                   {
                     properties =
                       {
                         id = Some "ann-1";
                         resource_id = Some "res-1";
                         type_ = "SpecificResource";
                         motivation = Some Linking;
                         created = Some "2020-03-04T05:06:07.000Z";
                         modified = None;
                         source = None;
                         exact = None;
                         selector = None;
                         creator = None;
                         generator = None;
                         instrument = None;
                       };
                     tags = [];
                     refused = "creator";
                   });
            annotation_updated = None;
            resource_stored = None;
            resource_read = None;
          };
          {
            why =
              "a row with no motivation is refused, by that name: a required \
               field is never given a value the row does not hold";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read =
              Some
                (Refused
                   {
                     properties =
                       {
                         id = Some "ann-1";
                         resource_id = Some "res-1";
                         type_ = "SpecificResource";
                         motivation = None;
                         created = Some "2020-03-04T05:06:07.000Z";
                         modified = None;
                         source = None;
                         exact = None;
                         selector = None;
                         creator =
                           Some
                             "{\"@type\": \"Person\", \"@id\": \
                              \"did:web:example.org:users:ada\"}";
                         generator = None;
                         instrument = None;
                       };
                     tags = [];
                     refused = "motivation";
                   });
            annotation_updated = None;
            resource_stored = None;
            resource_read = None;
          };
          {
            why =
              "a row with no created is refused, by that name: a required \
               field is never given a value the row does not hold";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read =
              Some
                (Refused
                   {
                     properties =
                       {
                         id = Some "ann-1";
                         resource_id = Some "res-1";
                         type_ = "SpecificResource";
                         motivation = Some Linking;
                         created = None;
                         modified = None;
                         source = None;
                         exact = None;
                         selector = None;
                         creator =
                           Some
                             "{\"@type\": \"Person\", \"@id\": \
                              \"did:web:example.org:users:ada\"}";
                         generator = None;
                         instrument = None;
                       };
                     tags = [];
                     refused = "created";
                   });
            annotation_updated = None;
            resource_stored = None;
            resource_read = None;
          };
          {
            why =
              "an update leaves the current annotation with the changed fields \
               replaced: here its whole body";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated =
              Some
                (Updated
                   {
                     current =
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
                                 ("source", `String "res-1");
                                 ( "selector",
                                   `Assoc
                                     [
                                       ("type", `String "TextQuoteSelector");
                                       ("exact", `String "Black Hawk");
                                       ("prefix", `String "Chief ");
                                       ("suffix", `String " led");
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
                         ];
                     updates =
                       {
                         body =
                           Some
                             [
                               `Assoc
                                 [
                                   ("type", `String "TextualBody");
                                   ("value", `String "Place");
                                   ("purpose", `String "tagging");
                                 ];
                               `Assoc
                                 [
                                   ("type", `String "SpecificResource");
                                   ("source", `String "res-3");
                                   ("purpose", `String "linking");
                                 ];
                             ];
                         modified = None;
                         target = None;
                         id = None;
                       };
                     annotation =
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
                                 ("source", `String "res-1");
                                 ( "selector",
                                   `Assoc
                                     [
                                       ("type", `String "TextQuoteSelector");
                                       ("exact", `String "Black Hawk");
                                       ("prefix", `String "Chief ");
                                       ("suffix", `String " led");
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
                                     ("type", `String "TextualBody");
                                     ("value", `String "Place");
                                     ("purpose", `String "tagging");
                                   ];
                                 `Assoc
                                   [
                                     ("type", `String "SpecificResource");
                                     ("source", `String "res-3");
                                     ("purpose", `String "linking");
                                   ];
                               ] );
                         ];
                   });
            resource_stored = None;
            resource_read = None;
          };
          {
            why =
              "a body updated to nothing takes the link and the tags with it";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated =
              Some
                (Updated
                   {
                     current =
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
                                 ("source", `String "res-1");
                                 ( "selector",
                                   `Assoc
                                     [
                                       ("type", `String "TextQuoteSelector");
                                       ("exact", `String "Black Hawk");
                                       ("prefix", `String "Chief ");
                                       ("suffix", `String " led");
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
                         ];
                     updates =
                       {
                         body = Some [];
                         modified = None;
                         target = None;
                         id = None;
                       };
                     annotation =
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
                                 ("source", `String "res-1");
                                 ( "selector",
                                   `Assoc
                                     [
                                       ("type", `String "TextQuoteSelector");
                                       ("exact", `String "Black Hawk");
                                       ("prefix", `String "Chief ");
                                       ("suffix", `String " led");
                                     ] );
                               ] );
                           ( "creator",
                             `Assoc
                               [
                                 ("@type", `String "Person");
                                 ("@id", `String "did:web:example.org:users:ada");
                               ] );
                           ("created", `String "2020-03-04T05:06:07.000Z");
                         ];
                   });
            resource_stored = None;
            resource_read = None;
          };
          {
            why =
              "a field the update does not name is unchanged, who made the \
               annotation and what it was made with among them";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated =
              Some
                (Updated
                   {
                     current =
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
                                 ("source", `String "res-1");
                                 ( "selector",
                                   `Assoc
                                     [
                                       ("type", `String "TextQuoteSelector");
                                       ("exact", `String "Black Hawk");
                                       ("prefix", `String "Chief ");
                                       ("suffix", `String " led");
                                     ] );
                               ] );
                           ( "creator",
                             `Assoc
                               [
                                 ("@type", `String "Person");
                                 ("@id", `String "did:web:example.org:users:ada");
                               ] );
                           ( "generator",
                             `Assoc
                               [
                                 ("@type", `String "Software");
                                 ( "@id",
                                   `String
                                     "did:web:example.org:agents:xynolog-worker"
                                 );
                               ] );
                           ( "instrument",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("name", `String "gemma3:27b");
                                     ("provider", `String "ollama");
                                   ];
                               ] );
                           ("created", `String "2020-03-04T05:06:07.000Z");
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
                         ];
                     updates =
                       {
                         body = None;
                         modified = Some "2021-01-02T03:04:05.000Z";
                         target = None;
                         id = None;
                       };
                     annotation =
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
                                 ("source", `String "res-1");
                                 ( "selector",
                                   `Assoc
                                     [
                                       ("type", `String "TextQuoteSelector");
                                       ("exact", `String "Black Hawk");
                                       ("prefix", `String "Chief ");
                                       ("suffix", `String " led");
                                     ] );
                               ] );
                           ( "creator",
                             `Assoc
                               [
                                 ("@type", `String "Person");
                                 ("@id", `String "did:web:example.org:users:ada");
                               ] );
                           ( "generator",
                             `Assoc
                               [
                                 ("@type", `String "Software");
                                 ( "@id",
                                   `String
                                     "did:web:example.org:agents:xynolog-worker"
                                 );
                               ] );
                           ( "instrument",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("name", `String "gemma3:27b");
                                     ("provider", `String "ollama");
                                   ];
                               ] );
                           ("created", `String "2020-03-04T05:06:07.000Z");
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
                           ("modified", `String "2021-01-02T03:04:05.000Z");
                         ];
                   });
            resource_stored = None;
            resource_read = None;
          };
          {
            why = "a selector may change; the resource it is on may not";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated =
              Some
                (Updated
                   {
                     current =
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
                                 ("source", `String "res-1");
                                 ( "selector",
                                   `Assoc
                                     [
                                       ("type", `String "TextQuoteSelector");
                                       ("exact", `String "Black Hawk");
                                       ("prefix", `String "Chief ");
                                       ("suffix", `String " led");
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
                         ];
                     updates =
                       {
                         body = None;
                         modified = None;
                         target =
                           Some
                             (`Assoc
                                [
                                  ("source", `String "res-1");
                                  ( "selector",
                                    `Assoc
                                      [
                                        ("type", `String "TextQuoteSelector");
                                        ("exact", `String "Cedar County");
                                      ] );
                                ]);
                         id = None;
                       };
                     annotation =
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
                                 ("source", `String "res-1");
                                 ( "selector",
                                   `Assoc
                                     [
                                       ("type", `String "TextQuoteSelector");
                                       ("exact", `String "Cedar County");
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
                         ];
                   });
            resource_stored = None;
            resource_read = None;
          };
          {
            why =
              "an annotation belongs to one resource for good: an update that \
               names another is refused";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated =
              Some
                (Refused
                   {
                     current =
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
                                 ("source", `String "res-1");
                                 ( "selector",
                                   `Assoc
                                     [
                                       ("type", `String "TextQuoteSelector");
                                       ("exact", `String "Black Hawk");
                                       ("prefix", `String "Chief ");
                                       ("suffix", `String " led");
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
                         ];
                     updates =
                       {
                         body = None;
                         modified = None;
                         target = Some (`Assoc [ ("source", `String "res-9") ]);
                         id = None;
                       };
                     refused = "res-9";
                   });
            resource_stored = None;
            resource_read = None;
          };
          {
            why =
              "an update cannot rename an annotation: the id stays the one it \
               was made under";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated =
              Some
                (Updated
                   {
                     current =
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
                                 ("source", `String "res-1");
                                 ( "selector",
                                   `Assoc
                                     [
                                       ("type", `String "TextQuoteSelector");
                                       ("exact", `String "Black Hawk");
                                       ("prefix", `String "Chief ");
                                       ("suffix", `String " led");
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
                         ];
                     updates =
                       {
                         body = Some [];
                         modified = None;
                         target = None;
                         id = Some "ann-other";
                       };
                     annotation =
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
                                 ("source", `String "res-1");
                                 ( "selector",
                                   `Assoc
                                     [
                                       ("type", `String "TextQuoteSelector");
                                       ("exact", `String "Black Hawk");
                                       ("prefix", `String "Chief ");
                                       ("suffix", `String " led");
                                     ] );
                               ] );
                           ( "creator",
                             `Assoc
                               [
                                 ("@type", `String "Person");
                                 ("@id", `String "did:web:example.org:users:ada");
                               ] );
                           ("created", `String "2020-03-04T05:06:07.000Z");
                         ];
                   });
            resource_stored = None;
            resource_read = None;
          };
          {
            why =
              "a resource is its name, entity types, format, checksum, storage \
               location, whether it is archived, when the record says it was \
               created and who the record says it is by, each without a name";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored =
              Some
                (Stored
                   {
                     resource =
                       `Assoc
                         [
                           ("@context", `String "https://schema.org/");
                           ("@id", `String "res-1");
                           ("name", `String "Cedar County, Iowa");
                           ( "entityTypes",
                             `List [ `String "Place"; `String "County" ] );
                           ( "representations",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("mediaType", `String "text/markdown");
                                     ("checksum", `String "sha256:abc");
                                     ("rel", `String "display");
                                     ( "storageUri",
                                       `String "file:///kb/cedar.md" );
                                   ];
                               ] );
                           ("archived", `Bool false);
                           ("dateCreated", `String "2020-03-04T05:06:07.000Z");
                           ( "wasAttributedTo",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("@type", `String "Person");
                                     ( "@id",
                                       `String "did:web:example.org:users:ada"
                                     );
                                     ("name", `String "Ada");
                                   ];
                                 `Assoc
                                   [
                                     ("@type", `String "Software");
                                     ( "@id",
                                       `String
                                         "did:web:example.org:agents:xynolog-worker"
                                     );
                                     ("name", `String "Xynolog Worker");
                                   ];
                               ] );
                         ];
                     properties =
                       {
                         id = "res-1";
                         name = "Cedar County, Iowa";
                         entity_types = [ "Place"; "County" ];
                         format = "text/markdown";
                         archived = false;
                         created = "2020-03-04T05:06:07.000Z";
                         content_checksum = "sha256:abc";
                         storage_uri = Some "file:///kb/cedar.md";
                         made_as = None;
                       };
                     json =
                       {
                         creator =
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
                             ];
                       };
                     holds =
                       `Assoc
                         [
                           ("@context", `String "https://schema.org/");
                           ("@id", `String "res-1");
                           ("name", `String "Cedar County, Iowa");
                           ( "entityTypes",
                             `List [ `String "Place"; `String "County" ] );
                           ( "representations",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("mediaType", `String "text/markdown");
                                     ("checksum", `String "sha256:abc");
                                     ("rel", `String "display");
                                     ( "storageUri",
                                       `String "file:///kb/cedar.md" );
                                   ];
                               ] );
                           ("archived", `Bool false);
                           ("dateCreated", `String "2020-03-04T05:06:07.000Z");
                           ( "wasAttributedTo",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("@type", `String "Person");
                                     ( "@id",
                                       `String "did:web:example.org:users:ada"
                                     );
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
                   });
            resource_read = None;
          };
          {
            why =
              "a representation stored nowhere has no storage property at all, \
               and none is read back";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored =
              Some
                (Stored
                   {
                     resource =
                       `Assoc
                         [
                           ("@context", `String "https://schema.org/");
                           ("@id", `String "res-1");
                           ("name", `String "Cedar County, Iowa");
                           ( "entityTypes",
                             `List [ `String "Place"; `String "County" ] );
                           ( "representations",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("mediaType", `String "text/markdown");
                                     ("checksum", `String "sha256:abc");
                                     ("rel", `String "display");
                                   ];
                               ] );
                           ("archived", `Bool false);
                           ("dateCreated", `String "2020-03-04T05:06:07.000Z");
                           ( "wasAttributedTo",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("@type", `String "Person");
                                     ( "@id",
                                       `String "did:web:example.org:users:ada"
                                     );
                                     ("name", `String "Ada");
                                   ];
                                 `Assoc
                                   [
                                     ("@type", `String "Software");
                                     ( "@id",
                                       `String
                                         "did:web:example.org:agents:xynolog-worker"
                                     );
                                     ("name", `String "Xynolog Worker");
                                   ];
                               ] );
                         ];
                     properties =
                       {
                         id = "res-1";
                         name = "Cedar County, Iowa";
                         entity_types = [ "Place"; "County" ];
                         format = "text/markdown";
                         archived = false;
                         created = "2020-03-04T05:06:07.000Z";
                         content_checksum = "sha256:abc";
                         storage_uri = None;
                         made_as = None;
                       };
                     json =
                       {
                         creator =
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
                             ];
                       };
                     holds =
                       `Assoc
                         [
                           ("@context", `String "https://schema.org/");
                           ("@id", `String "res-1");
                           ("name", `String "Cedar County, Iowa");
                           ( "entityTypes",
                             `List [ `String "Place"; `String "County" ] );
                           ( "representations",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("mediaType", `String "text/markdown");
                                     ("checksum", `String "sha256:abc");
                                     ("rel", `String "display");
                                   ];
                               ] );
                           ("archived", `Bool false);
                           ("dateCreated", `String "2020-03-04T05:06:07.000Z");
                           ( "wasAttributedTo",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("@type", `String "Person");
                                     ( "@id",
                                       `String "did:web:example.org:users:ada"
                                     );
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
                   });
            resource_read = None;
          };
          {
            why =
              "a resource made for a conversation says what it was made as, in \
               its row and when it is read back";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored =
              Some
                (Stored
                   {
                     resource =
                       `Assoc
                         [
                           ("@context", `String "https://schema.org/");
                           ("@id", `String "res-1");
                           ("name", `String "Cedar County, Iowa");
                           ("madeAs", `String "message");
                           ( "entityTypes",
                             `List [ `String "Place"; `String "County" ] );
                           ( "representations",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("mediaType", `String "text/markdown");
                                     ("checksum", `String "sha256:abc");
                                     ("rel", `String "display");
                                   ];
                               ] );
                           ("archived", `Bool false);
                           ("dateCreated", `String "2020-03-04T05:06:07.000Z");
                           ( "wasAttributedTo",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("@type", `String "Person");
                                     ( "@id",
                                       `String "did:web:example.org:users:ada"
                                     );
                                     ("name", `String "Ada");
                                   ];
                                 `Assoc
                                   [
                                     ("@type", `String "Software");
                                     ( "@id",
                                       `String
                                         "did:web:example.org:agents:xynolog-worker"
                                     );
                                     ("name", `String "Xynolog Worker");
                                   ];
                               ] );
                         ];
                     properties =
                       {
                         id = "res-1";
                         name = "Cedar County, Iowa";
                         entity_types = [ "Place"; "County" ];
                         format = "text/markdown";
                         archived = false;
                         created = "2020-03-04T05:06:07.000Z";
                         content_checksum = "sha256:abc";
                         storage_uri = None;
                         made_as = Some Message;
                       };
                     json =
                       {
                         creator =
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
                             ];
                       };
                     holds =
                       `Assoc
                         [
                           ("@context", `String "https://schema.org/");
                           ("@id", `String "res-1");
                           ("name", `String "Cedar County, Iowa");
                           ("madeAs", `String "message");
                           ( "entityTypes",
                             `List [ `String "Place"; `String "County" ] );
                           ( "representations",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("mediaType", `String "text/markdown");
                                     ("checksum", `String "sha256:abc");
                                     ("rel", `String "display");
                                   ];
                               ] );
                           ("archived", `Bool false);
                           ("dateCreated", `String "2020-03-04T05:06:07.000Z");
                           ( "wasAttributedTo",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("@type", `String "Person");
                                     ( "@id",
                                       `String "did:web:example.org:users:ada"
                                     );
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
                   });
            resource_read = None;
          };
          {
            why =
              "a resource with no archived flag is not archived, and one with \
               no entity types has none; one party it is by is stored as the \
               one";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored =
              Some
                (Stored
                   {
                     resource =
                       `Assoc
                         [
                           ("@context", `String "https://schema.org/");
                           ("@id", `String "res-1");
                           ("name", `String "Cedar County, Iowa");
                           ( "representations",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("mediaType", `String "text/markdown");
                                     ("checksum", `String "sha256:abc");
                                     ("rel", `String "display");
                                     ( "storageUri",
                                       `String "file:///kb/cedar.md" );
                                   ];
                               ] );
                           ("dateCreated", `String "2020-03-04T05:06:07.000Z");
                           ( "wasAttributedTo",
                             `Assoc
                               [
                                 ("@type", `String "Person");
                                 ("@id", `String "did:web:example.org:users:ada");
                                 ("name", `String "Ada");
                               ] );
                         ];
                     properties =
                       {
                         id = "res-1";
                         name = "Cedar County, Iowa";
                         entity_types = [];
                         format = "text/markdown";
                         archived = false;
                         created = "2020-03-04T05:06:07.000Z";
                         content_checksum = "sha256:abc";
                         storage_uri = Some "file:///kb/cedar.md";
                         made_as = None;
                       };
                     json =
                       {
                         creator =
                           `Assoc
                             [
                               ("@type", `String "Person");
                               ("@id", `String "did:web:example.org:users:ada");
                             ];
                       };
                     holds =
                       `Assoc
                         [
                           ("@context", `String "https://schema.org/");
                           ("@id", `String "res-1");
                           ("name", `String "Cedar County, Iowa");
                           ("entityTypes", `List []);
                           ( "representations",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("mediaType", `String "text/markdown");
                                     ("checksum", `String "sha256:abc");
                                     ("rel", `String "display");
                                     ( "storageUri",
                                       `String "file:///kb/cedar.md" );
                                   ];
                               ] );
                           ("archived", `Bool false);
                           ("dateCreated", `String "2020-03-04T05:06:07.000Z");
                           ( "wasAttributedTo",
                             `Assoc
                               [
                                 ("@type", `String "Person");
                                 ("@id", `String "did:web:example.org:users:ada");
                               ] );
                         ];
                   });
            resource_read = None;
          };
          {
            why =
              "the graph holds of a resource what its queries need and no \
               more: who made it and what it was made with, a description, a \
               draft flag, a byte size and every representation but the \
               display, wherever that is among them, are the views' to keep";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored =
              Some
                (Stored
                   {
                     resource =
                       `Assoc
                         [
                           ("@context", `String "https://schema.org/");
                           ("@id", `String "res-1");
                           ("name", `String "Cedar County, Iowa");
                           ( "entityTypes",
                             `List [ `String "Place"; `String "County" ] );
                           ( "representations",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("mediaType", `String "image/png");
                                     ("checksum", `String "sha256:def");
                                     ("rel", `String "thumbnail");
                                     ( "storageUri",
                                       `String "file:///kb/cedar.png" );
                                   ];
                                 `Assoc
                                   [
                                     ("mediaType", `String "text/markdown");
                                     ("checksum", `String "sha256:abc");
                                     ("rel", `String "display");
                                     ( "storageUri",
                                       `String "file:///kb/cedar.md" );
                                     ("byteSize", `Int 12);
                                     ( "instrument",
                                       `List
                                         [
                                           `Assoc
                                             [
                                               ("name", `String "gemma3:27b");
                                               ("provider", `String "ollama");
                                             ];
                                         ] );
                                   ];
                               ] );
                           ("archived", `Bool false);
                           ("dateCreated", `String "2020-03-04T05:06:07.000Z");
                           ( "wasAttributedTo",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("@type", `String "Person");
                                     ( "@id",
                                       `String "did:web:example.org:users:ada"
                                     );
                                     ("name", `String "Ada");
                                   ];
                                 `Assoc
                                   [
                                     ("@type", `String "Software");
                                     ( "@id",
                                       `String
                                         "did:web:example.org:agents:xynolog-worker"
                                     );
                                     ("name", `String "Xynolog Worker");
                                   ];
                               ] );
                           ("description", `String "A county");
                           ("dateModified", `String "2026-01-01T00:00:00.000Z");
                           ("isDraft", `Bool true);
                           ( "generator",
                             `Assoc
                               [
                                 ("@type", `String "Software");
                                 ( "@id",
                                   `String
                                     "did:web:example.org:agents:xynolog-worker"
                                 );
                                 ("name", `String "Xynolog Worker");
                               ] );
                           ( "instrument",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("name", `String "gemma3:27b");
                                     ("provider", `String "ollama");
                                   ];
                               ] );
                         ];
                     properties =
                       {
                         id = "res-1";
                         name = "Cedar County, Iowa";
                         entity_types = [ "Place"; "County" ];
                         format = "text/markdown";
                         archived = false;
                         created = "2020-03-04T05:06:07.000Z";
                         content_checksum = "sha256:abc";
                         storage_uri = Some "file:///kb/cedar.md";
                         made_as = None;
                       };
                     json =
                       {
                         creator =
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
                             ];
                       };
                     holds =
                       `Assoc
                         [
                           ("@context", `String "https://schema.org/");
                           ("@id", `String "res-1");
                           ("name", `String "Cedar County, Iowa");
                           ( "entityTypes",
                             `List [ `String "Place"; `String "County" ] );
                           ( "representations",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("mediaType", `String "text/markdown");
                                     ("checksum", `String "sha256:abc");
                                     ("rel", `String "display");
                                     ( "storageUri",
                                       `String "file:///kb/cedar.md" );
                                   ];
                               ] );
                           ("archived", `Bool false);
                           ("dateCreated", `String "2020-03-04T05:06:07.000Z");
                           ( "wasAttributedTo",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("@type", `String "Person");
                                     ( "@id",
                                       `String "did:web:example.org:users:ada"
                                     );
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
                   });
            resource_read = None;
          };
          {
            why =
              "a resource with no name is refused on the way in, by that name, \
               rather than stored as a row that could not be read back";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored =
              Some
                (Refused
                   {
                     resource =
                       `Assoc
                         [
                           ("@context", `String "https://schema.org/");
                           ("@id", `String "res-1");
                           ("name", `String "");
                           ( "entityTypes",
                             `List [ `String "Place"; `String "County" ] );
                           ( "representations",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("mediaType", `String "text/markdown");
                                     ("checksum", `String "sha256:abc");
                                     ("rel", `String "display");
                                     ( "storageUri",
                                       `String "file:///kb/cedar.md" );
                                   ];
                               ] );
                           ("archived", `Bool false);
                           ("dateCreated", `String "2020-03-04T05:06:07.000Z");
                           ( "wasAttributedTo",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("@type", `String "Person");
                                     ( "@id",
                                       `String "did:web:example.org:users:ada"
                                     );
                                     ("name", `String "Ada");
                                   ];
                                 `Assoc
                                   [
                                     ("@type", `String "Software");
                                     ( "@id",
                                       `String
                                         "did:web:example.org:agents:xynolog-worker"
                                     );
                                     ("name", `String "Xynolog Worker");
                                   ];
                               ] );
                         ];
                     refused = "name";
                   });
            resource_read = None;
          };
          {
            why =
              "a resource with no dateCreated is refused on the way in, by \
               that name, rather than stored as a row that could not be read \
               back";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored =
              Some
                (Refused
                   {
                     resource =
                       `Assoc
                         [
                           ("@context", `String "https://schema.org/");
                           ("@id", `String "res-1");
                           ("name", `String "Cedar County, Iowa");
                           ( "entityTypes",
                             `List [ `String "Place"; `String "County" ] );
                           ( "representations",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("mediaType", `String "text/markdown");
                                     ("checksum", `String "sha256:abc");
                                     ("rel", `String "display");
                                     ( "storageUri",
                                       `String "file:///kb/cedar.md" );
                                   ];
                               ] );
                           ("archived", `Bool false);
                           ( "wasAttributedTo",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("@type", `String "Person");
                                     ( "@id",
                                       `String "did:web:example.org:users:ada"
                                     );
                                     ("name", `String "Ada");
                                   ];
                                 `Assoc
                                   [
                                     ("@type", `String "Software");
                                     ( "@id",
                                       `String
                                         "did:web:example.org:agents:xynolog-worker"
                                     );
                                     ("name", `String "Xynolog Worker");
                                   ];
                               ] );
                         ];
                     refused = "dateCreated";
                   });
            resource_read = None;
          };
          {
            why =
              "a resource with no wasAttributedTo is refused on the way in, by \
               that name, rather than stored as a row that could not be read \
               back";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored =
              Some
                (Refused
                   {
                     resource =
                       `Assoc
                         [
                           ("@context", `String "https://schema.org/");
                           ("@id", `String "res-1");
                           ("name", `String "Cedar County, Iowa");
                           ( "entityTypes",
                             `List [ `String "Place"; `String "County" ] );
                           ( "representations",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("mediaType", `String "text/markdown");
                                     ("checksum", `String "sha256:abc");
                                     ("rel", `String "display");
                                     ( "storageUri",
                                       `String "file:///kb/cedar.md" );
                                   ];
                               ] );
                           ("archived", `Bool false);
                           ("dateCreated", `String "2020-03-04T05:06:07.000Z");
                         ];
                     refused = "wasAttributedTo";
                   });
            resource_read = None;
          };
          {
            why =
              "a resource with no representations is refused on the way in, by \
               that name, rather than stored as a row that could not be read \
               back";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored =
              Some
                (Refused
                   {
                     resource =
                       `Assoc
                         [
                           ("@context", `String "https://schema.org/");
                           ("@id", `String "res-1");
                           ("name", `String "Cedar County, Iowa");
                           ( "entityTypes",
                             `List [ `String "Place"; `String "County" ] );
                           ("representations", `List []);
                           ("archived", `Bool false);
                           ("dateCreated", `String "2020-03-04T05:06:07.000Z");
                           ( "wasAttributedTo",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("@type", `String "Person");
                                     ( "@id",
                                       `String "did:web:example.org:users:ada"
                                     );
                                     ("name", `String "Ada");
                                   ];
                                 `Assoc
                                   [
                                     ("@type", `String "Software");
                                     ( "@id",
                                       `String
                                         "did:web:example.org:agents:xynolog-worker"
                                     );
                                     ("name", `String "Xynolog Worker");
                                   ];
                               ] );
                         ];
                     refused = "representations";
                   });
            resource_read = None;
          };
          {
            why =
              "a resource with no display among its representations is refused \
               as one with none is: no other representation is its content";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored =
              Some
                (Refused
                   {
                     resource =
                       `Assoc
                         [
                           ("@context", `String "https://schema.org/");
                           ("@id", `String "res-1");
                           ("name", `String "Cedar County, Iowa");
                           ( "entityTypes",
                             `List [ `String "Place"; `String "County" ] );
                           ( "representations",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("mediaType", `String "text/markdown");
                                     ("checksum", `String "sha256:abc");
                                     ("rel", `String "source");
                                     ( "storageUri",
                                       `String "file:///kb/cedar.md" );
                                   ];
                               ] );
                           ("archived", `Bool false);
                           ("dateCreated", `String "2020-03-04T05:06:07.000Z");
                           ( "wasAttributedTo",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("@type", `String "Person");
                                     ( "@id",
                                       `String "did:web:example.org:users:ada"
                                     );
                                     ("name", `String "Ada");
                                   ];
                                 `Assoc
                                   [
                                     ("@type", `String "Software");
                                     ( "@id",
                                       `String
                                         "did:web:example.org:agents:xynolog-worker"
                                     );
                                     ("name", `String "Xynolog Worker");
                                   ];
                               ] );
                         ];
                     refused = "representations";
                   });
            resource_read = None;
          };
          {
            why =
              "a resource with no checksum is refused on the way in, by that \
               name, rather than stored as a row that could not be read back";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored =
              Some
                (Refused
                   {
                     resource =
                       `Assoc
                         [
                           ("@context", `String "https://schema.org/");
                           ("@id", `String "res-1");
                           ("name", `String "Cedar County, Iowa");
                           ( "entityTypes",
                             `List [ `String "Place"; `String "County" ] );
                           ( "representations",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("mediaType", `String "text/markdown");
                                     ("checksum", `String "");
                                     ("rel", `String "display");
                                     ( "storageUri",
                                       `String "file:///kb/cedar.md" );
                                   ];
                               ] );
                           ("archived", `Bool false);
                           ("dateCreated", `String "2020-03-04T05:06:07.000Z");
                           ( "wasAttributedTo",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("@type", `String "Person");
                                     ( "@id",
                                       `String "did:web:example.org:users:ada"
                                     );
                                     ("name", `String "Ada");
                                   ];
                                 `Assoc
                                   [
                                     ("@type", `String "Software");
                                     ( "@id",
                                       `String
                                         "did:web:example.org:agents:xynolog-worker"
                                     );
                                     ("name", `String "Xynolog Worker");
                                   ];
                               ] );
                         ];
                     refused = "checksum";
                   });
            resource_read = None;
          };
          {
            why =
              "a row is read as the resource, with its one representation \
               rebuilt";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored = None;
            resource_read =
              Some
                (Read
                   {
                     properties =
                       {
                         id = Some "res-1";
                         name = Some "Cedar County, Iowa";
                         entity_types = Some [ "Place"; "County" ];
                         format = Some "text/markdown";
                         archived = Some false;
                         created = Some "2020-03-04T05:06:07.000Z";
                         content_checksum = Some "sha256:abc";
                         storage_uri = "file:///kb/cedar.md";
                         made_as = None;
                         creator =
                           Some
                             "[{\"@type\": \"Person\", \"@id\": \
                              \"did:web:example.org:users:ada\"}, {\"@type\": \
                              \"Software\", \"@id\": \
                              \"did:web:example.org:agents:xynolog-worker\"}]";
                       };
                     resource =
                       `Assoc
                         [
                           ("@context", `String "https://schema.org/");
                           ("@id", `String "res-1");
                           ("name", `String "Cedar County, Iowa");
                           ( "entityTypes",
                             `List [ `String "Place"; `String "County" ] );
                           ( "representations",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("mediaType", `String "text/markdown");
                                     ("checksum", `String "sha256:abc");
                                     ("rel", `String "display");
                                     ( "storageUri",
                                       `String "file:///kb/cedar.md" );
                                   ];
                               ] );
                           ("archived", `Bool false);
                           ("dateCreated", `String "2020-03-04T05:06:07.000Z");
                           ( "wasAttributedTo",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("@type", `String "Person");
                                     ( "@id",
                                       `String "did:web:example.org:users:ada"
                                     );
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
                   });
          };
          {
            why = "false and an empty list are values a row holds, not absence";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored = None;
            resource_read =
              Some
                (Read
                   {
                     properties =
                       {
                         id = Some "res-1";
                         name = Some "Cedar County, Iowa";
                         entity_types = Some [];
                         format = Some "text/markdown";
                         archived = Some false;
                         created = Some "2020-03-04T05:06:07.000Z";
                         content_checksum = Some "sha256:abc";
                         storage_uri = "file:///kb/cedar.md";
                         made_as = None;
                         creator =
                           Some
                             "[{\"@type\": \"Person\", \"@id\": \
                              \"did:web:example.org:users:ada\"}, {\"@type\": \
                              \"Software\", \"@id\": \
                              \"did:web:example.org:agents:xynolog-worker\"}]";
                       };
                     resource =
                       `Assoc
                         [
                           ("@context", `String "https://schema.org/");
                           ("@id", `String "res-1");
                           ("name", `String "Cedar County, Iowa");
                           ("entityTypes", `List []);
                           ( "representations",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("mediaType", `String "text/markdown");
                                     ("checksum", `String "sha256:abc");
                                     ("rel", `String "display");
                                     ( "storageUri",
                                       `String "file:///kb/cedar.md" );
                                   ];
                               ] );
                           ("archived", `Bool false);
                           ("dateCreated", `String "2020-03-04T05:06:07.000Z");
                           ( "wasAttributedTo",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("@type", `String "Person");
                                     ( "@id",
                                       `String "did:web:example.org:users:ada"
                                     );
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
                   });
          };
          {
            why = "a row that says what the resource was made as is read as one";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored = None;
            resource_read =
              Some
                (Read
                   {
                     properties =
                       {
                         id = Some "res-1";
                         name = Some "Cedar County, Iowa";
                         entity_types = Some [];
                         format = Some "text/markdown";
                         archived = Some false;
                         created = Some "2020-03-04T05:06:07.000Z";
                         content_checksum = Some "sha256:abc";
                         storage_uri = "file:///kb/cedar.md";
                         made_as = Some Tool_definitions;
                         creator =
                           Some
                             "[{\"@type\": \"Person\", \"@id\": \
                              \"did:web:example.org:users:ada\"}, {\"@type\": \
                              \"Software\", \"@id\": \
                              \"did:web:example.org:agents:xynolog-worker\"}]";
                       };
                     resource =
                       `Assoc
                         [
                           ("@context", `String "https://schema.org/");
                           ("@id", `String "res-1");
                           ("name", `String "Cedar County, Iowa");
                           ("madeAs", `String "tool-definitions");
                           ("entityTypes", `List []);
                           ( "representations",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("mediaType", `String "text/markdown");
                                     ("checksum", `String "sha256:abc");
                                     ("rel", `String "display");
                                     ( "storageUri",
                                       `String "file:///kb/cedar.md" );
                                   ];
                               ] );
                           ("archived", `Bool false);
                           ("dateCreated", `String "2020-03-04T05:06:07.000Z");
                           ( "wasAttributedTo",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("@type", `String "Person");
                                     ( "@id",
                                       `String "did:web:example.org:users:ada"
                                     );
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
                   });
          };
          {
            why = "a row with no id is refused, by that name";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored = None;
            resource_read =
              Some
                (Refused
                   {
                     properties =
                       {
                         id = None;
                         name = Some "Cedar County, Iowa";
                         entity_types = Some [ "Place"; "County" ];
                         format = Some "text/markdown";
                         archived = Some false;
                         created = Some "2020-03-04T05:06:07.000Z";
                         content_checksum = Some "sha256:abc";
                         storage_uri = "file:///kb/cedar.md";
                         made_as = None;
                         creator =
                           Some
                             "[{\"@type\": \"Person\", \"@id\": \
                              \"did:web:example.org:users:ada\"}, {\"@type\": \
                              \"Software\", \"@id\": \
                              \"did:web:example.org:agents:xynolog-worker\"}]";
                       };
                     refused = "id";
                   });
          };
          {
            why = "a row with no name is refused, by that name";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored = None;
            resource_read =
              Some
                (Refused
                   {
                     properties =
                       {
                         id = Some "res-1";
                         name = None;
                         entity_types = Some [ "Place"; "County" ];
                         format = Some "text/markdown";
                         archived = Some false;
                         created = Some "2020-03-04T05:06:07.000Z";
                         content_checksum = Some "sha256:abc";
                         storage_uri = "file:///kb/cedar.md";
                         made_as = None;
                         creator =
                           Some
                             "[{\"@type\": \"Person\", \"@id\": \
                              \"did:web:example.org:users:ada\"}, {\"@type\": \
                              \"Software\", \"@id\": \
                              \"did:web:example.org:agents:xynolog-worker\"}]";
                       };
                     refused = "name";
                   });
          };
          {
            why = "a row with no entityTypes is refused, by that name";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored = None;
            resource_read =
              Some
                (Refused
                   {
                     properties =
                       {
                         id = Some "res-1";
                         name = Some "Cedar County, Iowa";
                         entity_types = None;
                         format = Some "text/markdown";
                         archived = Some false;
                         created = Some "2020-03-04T05:06:07.000Z";
                         content_checksum = Some "sha256:abc";
                         storage_uri = "file:///kb/cedar.md";
                         made_as = None;
                         creator =
                           Some
                             "[{\"@type\": \"Person\", \"@id\": \
                              \"did:web:example.org:users:ada\"}, {\"@type\": \
                              \"Software\", \"@id\": \
                              \"did:web:example.org:agents:xynolog-worker\"}]";
                       };
                     refused = "entityTypes";
                   });
          };
          {
            why = "a row with no format is refused, by that name";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored = None;
            resource_read =
              Some
                (Refused
                   {
                     properties =
                       {
                         id = Some "res-1";
                         name = Some "Cedar County, Iowa";
                         entity_types = Some [ "Place"; "County" ];
                         format = None;
                         archived = Some false;
                         created = Some "2020-03-04T05:06:07.000Z";
                         content_checksum = Some "sha256:abc";
                         storage_uri = "file:///kb/cedar.md";
                         made_as = None;
                         creator =
                           Some
                             "[{\"@type\": \"Person\", \"@id\": \
                              \"did:web:example.org:users:ada\"}, {\"@type\": \
                              \"Software\", \"@id\": \
                              \"did:web:example.org:agents:xynolog-worker\"}]";
                       };
                     refused = "format";
                   });
          };
          {
            why = "a row with no archived is refused, by that name";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored = None;
            resource_read =
              Some
                (Refused
                   {
                     properties =
                       {
                         id = Some "res-1";
                         name = Some "Cedar County, Iowa";
                         entity_types = Some [ "Place"; "County" ];
                         format = Some "text/markdown";
                         archived = None;
                         created = Some "2020-03-04T05:06:07.000Z";
                         content_checksum = Some "sha256:abc";
                         storage_uri = "file:///kb/cedar.md";
                         made_as = None;
                         creator =
                           Some
                             "[{\"@type\": \"Person\", \"@id\": \
                              \"did:web:example.org:users:ada\"}, {\"@type\": \
                              \"Software\", \"@id\": \
                              \"did:web:example.org:agents:xynolog-worker\"}]";
                       };
                     refused = "archived";
                   });
          };
          {
            why = "a row with no created is refused, by that name";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored = None;
            resource_read =
              Some
                (Refused
                   {
                     properties =
                       {
                         id = Some "res-1";
                         name = Some "Cedar County, Iowa";
                         entity_types = Some [ "Place"; "County" ];
                         format = Some "text/markdown";
                         archived = Some false;
                         created = None;
                         content_checksum = Some "sha256:abc";
                         storage_uri = "file:///kb/cedar.md";
                         made_as = None;
                         creator =
                           Some
                             "[{\"@type\": \"Person\", \"@id\": \
                              \"did:web:example.org:users:ada\"}, {\"@type\": \
                              \"Software\", \"@id\": \
                              \"did:web:example.org:agents:xynolog-worker\"}]";
                       };
                     refused = "created";
                   });
          };
          {
            why = "a row with no creator is refused, by that name";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored = None;
            resource_read =
              Some
                (Refused
                   {
                     properties =
                       {
                         id = Some "res-1";
                         name = Some "Cedar County, Iowa";
                         entity_types = Some [ "Place"; "County" ];
                         format = Some "text/markdown";
                         archived = Some false;
                         created = Some "2020-03-04T05:06:07.000Z";
                         content_checksum = Some "sha256:abc";
                         storage_uri = "file:///kb/cedar.md";
                         made_as = None;
                         creator = None;
                       };
                     refused = "creator";
                   });
          };
          {
            why = "a row with no contentChecksum is refused, by that name";
            conversation_stored = None;
            turn_stored = None;
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored = None;
            resource_read =
              Some
                (Refused
                   {
                     properties =
                       {
                         id = Some "res-1";
                         name = Some "Cedar County, Iowa";
                         entity_types = Some [ "Place"; "County" ];
                         format = Some "text/markdown";
                         archived = Some false;
                         created = Some "2020-03-04T05:06:07.000Z";
                         content_checksum = None;
                         storage_uri = "file:///kb/cedar.md";
                         made_as = None;
                         creator =
                           Some
                             "[{\"@type\": \"Person\", \"@id\": \
                              \"did:web:example.org:users:ada\"}, {\"@type\": \
                              \"Software\", \"@id\": \
                              \"did:web:example.org:agents:xynolog-worker\"}]";
                       };
                     refused = "contentChecksum";
                   });
          };
          {
            why =
              "a conversation is its id and when it began, which is when its \
               first turn was recorded";
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored = None;
            resource_read = None;
            turn_stored = None;
            conversation_stored =
              Some
                {
                  conversation_id = "c-1";
                  began = "2020-03-04T05:06:07.000Z";
                  properties =
                    { id = "c-1"; created = "2020-03-04T05:06:07.000Z" };
                };
          };
          {
            why =
              "a turn's row is known by its conversation's id and its own, so \
               that one id in two conversations is two turns";
            annotation_stored = None;
            annotation_read = None;
            annotation_updated = None;
            resource_stored = None;
            resource_read = None;
            conversation_stored = None;
            turn_stored =
              Some
                {
                  conversation_id = "c-1";
                  turn_id = "t-1";
                  properties =
                    { id = "c-1/t-1"; conversation_id = "c-1"; turn_id = "t-1" };
                };
          };
        ];
    }
