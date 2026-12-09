open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Session_cache_cases

let v =
  Author.table "session" "cache-cases" ~stamp
    {
      comment =
        "What a client keeps of its queries and of its stream in a \
         SessionStorage, and what it keeps of what another client wrote there: \
         the queries definitions/tables/client/refresh.ml marks `persisted`, \
         and definitions/tables/session/stored.ml's `wholeKey`, \
         `cacheDocument` and `lastEventIds`, case by case. Every SDK runs \
         every case through its own persister for the case's query, under the \
         key definitions/tables/session/stored.ml gives it for a knowledge \
         base and a person of the runner's choosing (`cacheKeyPrefix`, the \
         knowledge base's id, `.`, the person's key, `.`, the query's name; \
         `lastEventIdKeyPrefix`, the knowledge base's id, `.` and the person's \
         key), and fails on a difference. `cases` are loads: `stored` is kept \
         under the query's key as its JSON text, or `storedText` as it is; \
         `kept` is every entry the load keeps, each its `key` as the document \
         writes it and its `value`, compared as a map, as the entries' order \
         is no part of the rule. `writes`: `held` is what the query's cache \
         holds once its answers came, each entry its `key` and its `value`; \
         `written` is the document the save writes, its `version` and its \
         `entries`, each entry stated by its `key` and its `value` and \
         compared as a map, and each entry the save writes ends with its \
         stamp, an integer of at least 0 (which one is the clock's, no part of \
         the rule). `refusedWrites` are writes as `writes` are, over a storage \
         that refuses the first write of the query's document: the cache still \
         owes its save after it, and disposal's flush, which the storage \
         takes, writes `written`. `places` are loads of `lastEventIds`: \
         `stored` or `storedText` as for `cases`, and `kept` the places the \
         load keeps. Every value is a wire value its query's `value` in \
         definitions/tables/client/refresh.ml holds, except where a case's \
         name says it is not the query's.";
      cases =
        [
          Resource
            {
              name = "a resource's document";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `Int 1);
                       ( "entries",
                         `List
                           [
                             `List
                               [
                                 `String "res-1";
                                 `Assoc
                                   [
                                     ("@context", `String "https://schema.org/");
                                     ("@id", `String "res-1");
                                     ("name", `String "One");
                                     ("representations", `List []);
                                   ];
                                 `Int 1000;
                               ];
                             `List
                               [
                                 `String "res-2";
                                 `Assoc
                                   [
                                     ("@context", `String "https://schema.org/");
                                     ("@id", `String "res-2");
                                     ("name", `String "Two");
                                     ("representations", `List []);
                                   ];
                                 `Int 2000;
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept =
                [
                  {
                    key = "res-1";
                    value =
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-1");
                          ("name", `String "One");
                          ("representations", `List []);
                        ];
                  };
                  {
                    key = "res-2";
                    value =
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-2");
                          ("name", `String "Two");
                          ("representations", `List []);
                        ];
                  };
                ];
            };
          Annotations
            {
              name = "an annotations document";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `Int 1);
                       ( "entries",
                         `List
                           [
                             `List
                               [
                                 `String "res-1";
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
                                               ("type", `String "Annotation");
                                               ("id", `String "ann-1");
                                               ( "motivation",
                                                 `String "highlighting" );
                                               ( "target",
                                                 `Assoc
                                                   [
                                                     ("source", `String "res-1");
                                                   ] );
                                               ( "created",
                                                 `String
                                                   "2026-01-01T00:00:00.000Z" );
                                             ];
                                         ] );
                                     ("total", `Int 1);
                                   ];
                                 `Int 1000;
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept =
                [
                  {
                    key = "res-1";
                    value =
                      `Assoc
                        [
                          ( "annotations",
                            `List
                              [
                                `Assoc
                                  [
                                    ( "@context",
                                      `String "http://www.w3.org/ns/anno.jsonld"
                                    );
                                    ("type", `String "Annotation");
                                    ("id", `String "ann-1");
                                    ("motivation", `String "highlighting");
                                    ( "target",
                                      `Assoc [ ("source", `String "res-1") ] );
                                    ( "created",
                                      `String "2026-01-01T00:00:00.000Z" );
                                  ];
                              ] );
                          ("total", `Int 1);
                        ];
                  };
                ];
            };
          Annotation
            {
              name = "an annotation's document";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `Int 1);
                       ( "entries",
                         `List
                           [
                             `List
                               [
                                 `String "ann-1";
                                 `Assoc
                                   [
                                     ( "@context",
                                       `String
                                         "http://www.w3.org/ns/anno.jsonld" );
                                     ("type", `String "Annotation");
                                     ("id", `String "ann-1");
                                     ("motivation", `String "highlighting");
                                     ( "target",
                                       `Assoc [ ("source", `String "res-1") ] );
                                     ( "created",
                                       `String "2026-01-01T00:00:00.000Z" );
                                   ];
                                 `Int 1000;
                               ];
                             `List
                               [
                                 `String "ann-2";
                                 `Assoc
                                   [
                                     ( "@context",
                                       `String
                                         "http://www.w3.org/ns/anno.jsonld" );
                                     ("type", `String "Annotation");
                                     ("id", `String "ann-2");
                                     ("motivation", `String "highlighting");
                                     ( "target",
                                       `Assoc [ ("source", `String "res-1") ] );
                                     ( "created",
                                       `String "2026-01-01T00:00:00.000Z" );
                                   ];
                                 `Int 1000;
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept =
                [
                  {
                    key = "ann-1";
                    value =
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-1");
                          ("motivation", `String "highlighting");
                          ("target", `Assoc [ ("source", `String "res-1") ]);
                          ("created", `String "2026-01-01T00:00:00.000Z");
                        ];
                  };
                  {
                    key = "ann-2";
                    value =
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-2");
                          ("motivation", `String "highlighting");
                          ("target", `Assoc [ ("source", `String "res-1") ]);
                          ("created", `String "2026-01-01T00:00:00.000Z");
                        ];
                  };
                ];
            };
          Entity_types
            {
              name = "the entity types' document";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `Int 1);
                       ( "entries",
                         `List
                           [
                             `List
                               [
                                 `String "_";
                                 `List [ `String "Person"; `String "Place" ];
                                 `Int 1000;
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept = [ { key = "_"; value = [ "Person"; "Place" ] } ];
            };
          Tag_schemas
            {
              name = "the tag schemas' document";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `Int 1);
                       ( "entries",
                         `List
                           [
                             `List
                               [
                                 `String "_";
                                 `List
                                   [
                                     `Assoc
                                       [
                                         ("id", `String "kinds");
                                         ("name", `String "Kinds");
                                         ( "description",
                                           `String
                                             "What kind of claim a passage \
                                              makes." );
                                         ("domain", `String "general");
                                         ( "tags",
                                           `List
                                             [
                                               `Assoc
                                                 [
                                                   ("name", `String "Claim");
                                                   ( "description",
                                                     `String
                                                       "A statement put \
                                                        forward as true." );
                                                   ( "examples",
                                                     `List
                                                       [
                                                         `String
                                                           "The bridge opened \
                                                            in spring.";
                                                       ] );
                                                 ];
                                             ] );
                                       ];
                                   ];
                                 `Int 1000;
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept =
                [
                  {
                    key = "_";
                    value =
                      [
                        `Assoc
                          [
                            ("id", `String "kinds");
                            ("name", `String "Kinds");
                            ( "description",
                              `String "What kind of claim a passage makes." );
                            ("domain", `String "general");
                            ( "tags",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("name", `String "Claim");
                                      ( "description",
                                        `String
                                          "A statement put forward as true." );
                                      ( "examples",
                                        `List
                                          [
                                            `String
                                              "The bridge opened in spring.";
                                          ] );
                                    ];
                                ] );
                          ];
                      ];
                  };
                ];
            };
          Resource
            {
              name = "an empty document";
              stored =
                Some (`Assoc [ ("version", `Int 1); ("entries", `List []) ]);
              stored_text = None;
              kept = [];
            };
          Resource
            {
              name = "a member the document does not state is no part of it";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `Int 1);
                       ("writtenAt", `Int 1000);
                       ( "entries",
                         `List
                           [
                             `List
                               [
                                 `String "res-1";
                                 `Assoc
                                   [
                                     ("@context", `String "https://schema.org/");
                                     ("@id", `String "res-1");
                                     ("name", `String "One");
                                     ("representations", `List []);
                                   ];
                                 `Int 1000;
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept =
                [
                  {
                    key = "res-1";
                    value =
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-1");
                          ("name", `String "One");
                          ("representations", `List []);
                        ];
                  };
                ];
            };
          Resource
            {
              name = "text that is no JSON";
              stored = None;
              stored_text = Some "{\"version\":1,\"entries\":[";
              kept = [];
            };
          Resource
            {
              name =
                "a number no double holds in a value is no JSON: nothing is \
                 kept, the entry beside it neither";
              stored = None;
              stored_text =
                Some
                  "{\"version\": 1, \"entries\": [[\"res-1\", {\"@context\": \
                   \"https://schema.org/\", \"@id\": \"res-1\", \"name\": \
                   \"One\", \"representations\": []}, 1000], [\"res-2\", \
                   {\"@context\": \"https://schema.org/\", \"@id\": \"res-2\", \
                   \"name\": \"Two\", \"representations\": [], \"size\": \
                   1e400}, 1000]]}";
              kept = [];
            };
          Resource
            {
              name =
                "a number no double holds as a key is no JSON: nothing is kept";
              stored = None;
              stored_text =
                Some
                  "{\"version\": 1, \"entries\": [[\"res-1\", {\"@context\": \
                   \"https://schema.org/\", \"@id\": \"res-1\", \"name\": \
                   \"One\", \"representations\": []}, 1000], [-1e400, \
                   {\"@context\": \"https://schema.org/\", \"@id\": \"res-2\", \
                   \"name\": \"Two\", \"representations\": []}, 1000]]}";
              kept = [];
            };
          Resource
            {
              name =
                "an integer of 400 digits as a stamp is no JSON: nothing is \
                 kept";
              stored = None;
              stored_text =
                Some
                  ("{\"version\": 1, \"entries\": [[\"res-1\", {\"@context\": \
                    \"https://schema.org/\", \"@id\": \"res-1\", \"name\": \
                    \"One\", \"representations\": []}, 1" ^ String.make 399 '0'
                 ^ "]]}");
              kept = [];
            };
          Resource
            {
              name =
                "a raw U+0001 in a stored string is no JSON: nothing is kept";
              stored = None;
              stored_text =
                Some
                  "{\"version\": 1, \"entries\": [[\"res-1\", {\"@context\": \
                   \"https://schema.org/\", \"@id\": \"res-1\", \"name\": \
                   \"O\001ne\", \"representations\": []}, 1000]]}";
              kept = [];
            };
          Resource
            {
              name = "a document that is no object";
              stored =
                Some
                  (`List
                     [
                       `List
                         [
                           `String "res-1";
                           `Assoc
                             [
                               ("@context", `String "https://schema.org/");
                               ("@id", `String "res-1");
                               ("name", `String "One");
                               ("representations", `List []);
                             ];
                           `Int 1000;
                         ];
                     ]);
              stored_text = None;
              kept = [];
            };
          Resource
            {
              name = "a document of another version";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `Int 2);
                       ( "entries",
                         `List
                           [
                             `List
                               [
                                 `String "res-1";
                                 `Assoc
                                   [
                                     ("@context", `String "https://schema.org/");
                                     ("@id", `String "res-1");
                                     ("name", `String "One");
                                     ("representations", `List []);
                                   ];
                                 `Int 1000;
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept = [];
            };
          Resource
            {
              name = "a document with no version";
              stored =
                Some
                  (`Assoc
                     [
                       ( "entries",
                         `List
                           [
                             `List
                               [
                                 `String "res-1";
                                 `Assoc
                                   [
                                     ("@context", `String "https://schema.org/");
                                     ("@id", `String "res-1");
                                     ("name", `String "One");
                                     ("representations", `List []);
                                   ];
                                 `Int 1000;
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept = [];
            };
          Resource
            {
              name = "a version that is text";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `String "1");
                       ( "entries",
                         `List
                           [
                             `List
                               [
                                 `String "res-1";
                                 `Assoc
                                   [
                                     ("@context", `String "https://schema.org/");
                                     ("@id", `String "res-1");
                                     ("name", `String "One");
                                     ("representations", `List []);
                                   ];
                                 `Int 1000;
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept = [];
            };
          Resource
            {
              name = "entries that are no list";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `Int 1);
                       ( "entries",
                         `Assoc
                           [
                             ( "res-1",
                               `Assoc
                                 [
                                   ("@context", `String "https://schema.org/");
                                   ("@id", `String "res-1");
                                   ("name", `String "One");
                                   ("representations", `List []);
                                 ] );
                           ] );
                     ]);
              stored_text = None;
              kept = [];
            };
          Resource
            {
              name = "an entry that is no list drops the document";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `Int 1);
                       ( "entries",
                         `List
                           [
                             `List
                               [
                                 `String "res-1";
                                 `Assoc
                                   [
                                     ("@context", `String "https://schema.org/");
                                     ("@id", `String "res-1");
                                     ("name", `String "One");
                                     ("representations", `List []);
                                   ];
                                 `Int 1000;
                               ];
                             `Assoc
                               [
                                 ("key", `String "res-2");
                                 ( "value",
                                   `Assoc
                                     [
                                       ( "@context",
                                         `String "https://schema.org/" );
                                       ("@id", `String "res-2");
                                       ("name", `String "Two");
                                       ("representations", `List []);
                                     ] );
                                 ("at", `Int 2000);
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept = [];
            };
          Resource
            {
              name = "an entry of two items drops the document";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `Int 1);
                       ( "entries",
                         `List
                           [
                             `List
                               [
                                 `String "res-1";
                                 `Assoc
                                   [
                                     ("@context", `String "https://schema.org/");
                                     ("@id", `String "res-1");
                                     ("name", `String "One");
                                     ("representations", `List []);
                                   ];
                                 `Int 1000;
                               ];
                             `List
                               [
                                 `String "res-2";
                                 `Assoc
                                   [
                                     ("@context", `String "https://schema.org/");
                                     ("@id", `String "res-2");
                                     ("name", `String "Two");
                                     ("representations", `List []);
                                   ];
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept = [];
            };
          Resource
            {
              name = "an entry of four items drops the document";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `Int 1);
                       ( "entries",
                         `List
                           [
                             `List
                               [
                                 `String "res-1";
                                 `Assoc
                                   [
                                     ("@context", `String "https://schema.org/");
                                     ("@id", `String "res-1");
                                     ("name", `String "One");
                                     ("representations", `List []);
                                   ];
                                 `Int 1000;
                               ];
                             `List
                               [
                                 `String "res-2";
                                 `Assoc
                                   [
                                     ("@context", `String "https://schema.org/");
                                     ("@id", `String "res-2");
                                     ("name", `String "Two");
                                     ("representations", `List []);
                                   ];
                                 `Int 2000;
                                 `Int 3000;
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept = [];
            };
          Resource
            {
              name = "a stamp that is text drops the document";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `Int 1);
                       ( "entries",
                         `List
                           [
                             `List
                               [
                                 `String "res-1";
                                 `Assoc
                                   [
                                     ("@context", `String "https://schema.org/");
                                     ("@id", `String "res-1");
                                     ("name", `String "One");
                                     ("representations", `List []);
                                   ];
                                 `Int 1000;
                               ];
                             `List
                               [
                                 `String "res-2";
                                 `Assoc
                                   [
                                     ("@context", `String "https://schema.org/");
                                     ("@id", `String "res-2");
                                     ("name", `String "Two");
                                     ("representations", `List []);
                                   ];
                                 `String "2000";
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept = [];
            };
          Resource
            {
              name = "a negative stamp drops the document";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `Int 1);
                       ( "entries",
                         `List
                           [
                             `List
                               [
                                 `String "res-1";
                                 `Assoc
                                   [
                                     ("@context", `String "https://schema.org/");
                                     ("@id", `String "res-1");
                                     ("name", `String "One");
                                     ("representations", `List []);
                                   ];
                                 `Int 1000;
                               ];
                             `List
                               [
                                 `String "res-2";
                                 `Assoc
                                   [
                                     ("@context", `String "https://schema.org/");
                                     ("@id", `String "res-2");
                                     ("name", `String "Two");
                                     ("representations", `List []);
                                   ];
                                 `Int (-1);
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept = [];
            };
          Resource
            {
              name = "a stamp that is no whole number drops the document";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `Int 1);
                       ( "entries",
                         `List
                           [
                             `List
                               [
                                 `String "res-1";
                                 `Assoc
                                   [
                                     ("@context", `String "https://schema.org/");
                                     ("@id", `String "res-1");
                                     ("name", `String "One");
                                     ("representations", `List []);
                                   ];
                                 `Int 1000;
                               ];
                             `List
                               [
                                 `String "res-2";
                                 `Assoc
                                   [
                                     ("@context", `String "https://schema.org/");
                                     ("@id", `String "res-2");
                                     ("name", `String "Two");
                                     ("representations", `List []);
                                   ];
                                 `Float 2000.5;
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept = [];
            };
          Resource
            {
              name = "a value that is not the query's is skipped";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `Int 1);
                       ( "entries",
                         `List
                           [
                             `List
                               [
                                 `String "res-1";
                                 `Assoc [ ("name", `String "One") ];
                                 `Int 1000;
                               ];
                             `List
                               [
                                 `String "res-2";
                                 `Assoc
                                   [
                                     ("@context", `String "https://schema.org/");
                                     ("@id", `String "res-2");
                                     ("name", `String "Two");
                                     ("representations", `List []);
                                   ];
                                 `Int 2000;
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept =
                [
                  {
                    key = "res-2";
                    value =
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-2");
                          ("name", `String "Two");
                          ("representations", `List []);
                        ];
                  };
                ];
            };
          Resource
            {
              name = "a null value is skipped";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `Int 1);
                       ( "entries",
                         `List
                           [
                             `List [ `String "res-1"; `Null; `Int 1000 ];
                             `List
                               [
                                 `String "res-2";
                                 `Assoc
                                   [
                                     ("@context", `String "https://schema.org/");
                                     ("@id", `String "res-2");
                                     ("name", `String "Two");
                                     ("representations", `List []);
                                   ];
                                 `Int 2000;
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept =
                [
                  {
                    key = "res-2";
                    value =
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-2");
                          ("name", `String "Two");
                          ("representations", `List []);
                        ];
                  };
                ];
            };
          Resource
            {
              name = "a key that is no resource's id is skipped";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `Int 1);
                       ( "entries",
                         `List
                           [
                             `List
                               [
                                 `String "not an id!";
                                 `Assoc
                                   [
                                     ("@context", `String "https://schema.org/");
                                     ("@id", `String "res-1");
                                     ("name", `String "One");
                                     ("representations", `List []);
                                   ];
                                 `Int 1000;
                               ];
                             `List
                               [
                                 `String "res-2";
                                 `Assoc
                                   [
                                     ("@context", `String "https://schema.org/");
                                     ("@id", `String "res-2");
                                     ("name", `String "Two");
                                     ("representations", `List []);
                                   ];
                                 `Int 2000;
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept =
                [
                  {
                    key = "res-2";
                    value =
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-2");
                          ("name", `String "Two");
                          ("representations", `List []);
                        ];
                  };
                ];
            };
          Annotation
            {
              name = "a key that is no annotation's id is skipped";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `Int 1);
                       ( "entries",
                         `List
                           [
                             `List
                               [
                                 `Assoc
                                   [
                                     ("resource", `String "res-1");
                                     ("annotation", `String "ann-1");
                                   ];
                                 `Assoc
                                   [
                                     ( "@context",
                                       `String
                                         "http://www.w3.org/ns/anno.jsonld" );
                                     ("type", `String "Annotation");
                                     ("id", `String "ann-1");
                                     ("motivation", `String "highlighting");
                                     ( "target",
                                       `Assoc [ ("source", `String "res-1") ] );
                                     ( "created",
                                       `String "2026-01-01T00:00:00.000Z" );
                                   ];
                                 `Int 1000;
                               ];
                             `List
                               [
                                 `String "ann-2";
                                 `Assoc
                                   [
                                     ( "@context",
                                       `String
                                         "http://www.w3.org/ns/anno.jsonld" );
                                     ("type", `String "Annotation");
                                     ("id", `String "ann-2");
                                     ("motivation", `String "highlighting");
                                     ( "target",
                                       `Assoc [ ("source", `String "res-1") ] );
                                     ( "created",
                                       `String "2026-01-01T00:00:00.000Z" );
                                   ];
                                 `Int 1000;
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept =
                [
                  {
                    key = "ann-2";
                    value =
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-2");
                          ("motivation", `String "highlighting");
                          ("target", `Assoc [ ("source", `String "res-1") ]);
                          ("created", `String "2026-01-01T00:00:00.000Z");
                        ];
                  };
                ];
            };
          Annotations
            {
              name = "the annotation list alone is not what annotations keeps";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `Int 1);
                       ( "entries",
                         `List
                           [
                             `List
                               [
                                 `String "res-1";
                                 `List
                                   [
                                     `Assoc
                                       [
                                         ( "@context",
                                           `String
                                             "http://www.w3.org/ns/anno.jsonld"
                                         );
                                         ("type", `String "Annotation");
                                         ("id", `String "ann-1");
                                         ("motivation", `String "highlighting");
                                         ( "target",
                                           `Assoc
                                             [ ("source", `String "res-1") ] );
                                         ( "created",
                                           `String "2026-01-01T00:00:00.000Z" );
                                       ];
                                   ];
                                 `Int 1000;
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept = [];
            };
          Entity_types
            {
              name =
                "a query per nothing keeps its entry under the whole key alone";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `Int 1);
                       ( "entries",
                         `List
                           [
                             `List
                               [
                                 `Assoc [];
                                 `List [ `String "Person"; `String "Place" ];
                                 `Int 1000;
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept = [];
            };
          Entity_types
            {
              name =
                "an entry of a query per nothing under another text is skipped";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `Int 1);
                       ( "entries",
                         `List
                           [
                             `List
                               [
                                 `String "_";
                                 `List [ `String "Person"; `String "Place" ];
                                 `Int 1000;
                               ];
                             `List
                               [
                                 `String "x";
                                 `List [ `String "Place" ];
                                 `Int 1000;
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept = [ { key = "_"; value = [ "Person"; "Place" ] } ];
            };
          Entity_types
            {
              name =
                "a number is its value: a version written 1.0 and a stamp \
                 written 1e3";
              stored = None;
              stored_text =
                Some
                  "{\"version\":1.0,\"entries\":[[\"_\",[\"Person\",\"Place\"],1e3]]}";
              kept = [ { key = "_"; value = [ "Person"; "Place" ] } ];
            };
          Resource
            {
              name = "a stamp written with a zero fraction is a whole number";
              stored = None;
              stored_text =
                Some
                  "{\"version\": 1, \"entries\": [[\"res-1\", {\"@context\": \
                   \"https://schema.org/\", \"@id\": \"res-1\", \"name\": \
                   \"One\", \"representations\": []}, 1000.0]]}";
              kept =
                [
                  {
                    key = "res-1";
                    value =
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-1");
                          ("name", `String "One");
                          ("representations", `List []);
                        ];
                  };
                ];
            };
          Tag_schemas
            {
              name = "tag schemas that are not the query's are skipped";
              stored =
                Some
                  (`Assoc
                     [
                       ("version", `Int 1);
                       ( "entries",
                         `List
                           [
                             `List
                               [
                                 `String "_";
                                 `List [ `Assoc [ ("id", `String "kinds") ] ];
                                 `Int 1000;
                               ];
                           ] );
                     ]);
              stored_text = None;
              kept = [];
            };
        ];
      writes =
        [
          Resource
            {
              name = "a resource";
              held =
                [
                  {
                    key = "res-1";
                    value =
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-1");
                          ("name", `String "One");
                          ("representations", `List []);
                        ];
                  };
                  {
                    key = "res-2";
                    value =
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-2");
                          ("name", `String "Two");
                          ("representations", `List []);
                        ];
                  };
                ];
              written =
                {
                  version = 1;
                  entries =
                    [
                      {
                        key = "res-1";
                        value =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-1");
                              ("name", `String "One");
                              ("representations", `List []);
                            ];
                      };
                      {
                        key = "res-2";
                        value =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-2");
                              ("name", `String "Two");
                              ("representations", `List []);
                            ];
                      };
                    ];
                };
            };
          Annotations
            {
              name = "a resource's annotations";
              held =
                [
                  {
                    key = "res-1";
                    value =
                      `Assoc
                        [
                          ( "annotations",
                            `List
                              [
                                `Assoc
                                  [
                                    ( "@context",
                                      `String "http://www.w3.org/ns/anno.jsonld"
                                    );
                                    ("type", `String "Annotation");
                                    ("id", `String "ann-1");
                                    ("motivation", `String "highlighting");
                                    ( "target",
                                      `Assoc [ ("source", `String "res-1") ] );
                                    ( "created",
                                      `String "2026-01-01T00:00:00.000Z" );
                                  ];
                              ] );
                          ("total", `Int 1);
                        ];
                  };
                ];
              written =
                {
                  version = 1;
                  entries =
                    [
                      {
                        key = "res-1";
                        value =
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
                                        ("type", `String "Annotation");
                                        ("id", `String "ann-1");
                                        ("motivation", `String "highlighting");
                                        ( "target",
                                          `Assoc [ ("source", `String "res-1") ]
                                        );
                                        ( "created",
                                          `String "2026-01-01T00:00:00.000Z" );
                                      ];
                                  ] );
                              ("total", `Int 1);
                            ];
                      };
                    ];
                };
            };
          Annotation
            {
              name = "an annotation";
              held =
                [
                  {
                    key = "ann-1";
                    value =
                      `Assoc
                        [
                          ( "@context",
                            `String "http://www.w3.org/ns/anno.jsonld" );
                          ("type", `String "Annotation");
                          ("id", `String "ann-1");
                          ("motivation", `String "highlighting");
                          ("target", `Assoc [ ("source", `String "res-1") ]);
                          ("created", `String "2026-01-01T00:00:00.000Z");
                        ];
                  };
                ];
              written =
                {
                  version = 1;
                  entries =
                    [
                      {
                        key = "ann-1";
                        value =
                          `Assoc
                            [
                              ( "@context",
                                `String "http://www.w3.org/ns/anno.jsonld" );
                              ("type", `String "Annotation");
                              ("id", `String "ann-1");
                              ("motivation", `String "highlighting");
                              ("target", `Assoc [ ("source", `String "res-1") ]);
                              ("created", `String "2026-01-01T00:00:00.000Z");
                            ];
                      };
                    ];
                };
            };
          Entity_types
            {
              name = "the entity types";
              held = [ { key = "_"; value = [ "Person"; "Place" ] } ];
              written =
                {
                  version = 1;
                  entries = [ { key = "_"; value = [ "Person"; "Place" ] } ];
                };
            };
          Tag_schemas
            {
              name = "the tag schemas";
              held =
                [
                  {
                    key = "_";
                    value =
                      [
                        `Assoc
                          [
                            ("id", `String "kinds");
                            ("name", `String "Kinds");
                            ( "description",
                              `String "What kind of claim a passage makes." );
                            ("domain", `String "general");
                            ( "tags",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("name", `String "Claim");
                                      ( "description",
                                        `String
                                          "A statement put forward as true." );
                                      ( "examples",
                                        `List
                                          [
                                            `String
                                              "The bridge opened in spring.";
                                          ] );
                                    ];
                                ] );
                          ];
                      ];
                  };
                ];
              written =
                {
                  version = 1;
                  entries =
                    [
                      {
                        key = "_";
                        value =
                          [
                            `Assoc
                              [
                                ("id", `String "kinds");
                                ("name", `String "Kinds");
                                ( "description",
                                  `String "What kind of claim a passage makes."
                                );
                                ("domain", `String "general");
                                ( "tags",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("name", `String "Claim");
                                          ( "description",
                                            `String
                                              "A statement put forward as true."
                                          );
                                          ( "examples",
                                            `List
                                              [
                                                `String
                                                  "The bridge opened in spring.";
                                              ] );
                                        ];
                                    ] );
                              ];
                          ];
                      };
                    ];
                };
            };
        ];
      refused_writes =
        [
          Entity_types
            {
              name = "the entity types, whose first write the storage refuses";
              held = [ { key = "_"; value = [ "Person"; "Place" ] } ];
              written =
                {
                  version = 1;
                  entries = [ { key = "_"; value = [ "Person"; "Place" ] } ];
                };
            };
          Resource
            {
              name = "a resource, whose first write the storage refuses";
              held =
                [
                  {
                    key = "res-1";
                    value =
                      `Assoc
                        [
                          ("@context", `String "https://schema.org/");
                          ("@id", `String "res-1");
                          ("name", `String "One");
                          ("representations", `List []);
                        ];
                  };
                ];
              written =
                {
                  version = 1;
                  entries =
                    [
                      {
                        key = "res-1";
                        value =
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "res-1");
                              ("name", `String "One");
                              ("representations", `List []);
                            ];
                      };
                    ];
                };
            };
        ];
      places =
        [
          {
            name = "places";
            stored =
              Some
                (`Assoc
                   [
                     ("res-1", `String "p-res-1-47");
                     ("res-2", `String "p-res-2-3");
                   ]);
            stored_text = None;
            kept = [ ("res-1", "p-res-1-47"); ("res-2", "p-res-2-3") ];
          };
          {
            name = "a place that is no persisted event's id is skipped";
            stored =
              Some
                (`Assoc
                   [
                     ("res-1", `String "e-res-1-47");
                     ("res-2", `String "p-res-2-3");
                   ]);
            stored_text = None;
            kept = [ ("res-2", "p-res-2-3") ];
          };
          {
            name = "a place that is no text is skipped";
            stored =
              Some
                (`Assoc [ ("res-1", `Int 47); ("res-2", `String "p-res-2-3") ]);
            stored_text = None;
            kept = [ ("res-2", "p-res-2-3") ];
          };
          {
            name = "a scope that is no resource's id is skipped";
            stored =
              Some
                (`Assoc
                   [
                     ("not an id!", `String "p-x-1");
                     ("res-2", `String "p-res-2-3");
                   ]);
            stored_text = None;
            kept = [ ("res-2", "p-res-2-3") ];
          };
          {
            name = "places that are no object are none";
            stored = Some (`List [ `String "res-1"; `String "p-res-1-47" ]);
            stored_text = None;
            kept = [];
          };
          {
            name = "text that is no JSON is no places";
            stored = None;
            stored_text = Some "{\"res-1\":";
            kept = [];
          };
        ];
    }
