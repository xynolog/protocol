open Definitions_examples
open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Live "invalidation"
    {
      about =
        "an event on an observed resource makes the client ask again for what \
         is observed, which keeps its value until the new one arrives; what \
         nobody has observed is not asked for, and an event on a resource \
         nobody observes never reaches the client (B7)";
      source =
        "contract/CACHE-SEMANTICS.md B7; definitions/tables/client/refresh.ml";
      planes = None;
      tier = Some Fleet;
      telemetry = None;
      steps =
        [
          Backend
            {
              backend = Listen;
              with_ =
                Some
                  [
                    ( "channels",
                      `List
                        [
                          `String "browse:resource-requested";
                          `String "browse:annotation-requested";
                          `String "browse:events-requested";
                          `String "gather:referenced-by-requested";
                          `String "browse:resources-requested";
                          `String "browse:entity-types-requested";
                          `String "browse:tag-schemas-requested";
                        ] );
                  ];
              turned_away = None;
            };
          Driver
            {
              driver = "open";
              with_ =
                Some
                  [
                    ( "timing",
                      `Assoc
                        [
                          ("busRequestTimeoutMs", `Int 5000);
                          ("invalidationWindowMs", `Int 100);
                          ("reconnectMs", `Int 50);
                          ("lazyRemoveMs", `Int 50);
                          ("lingerMs", `Int 50);
                        ] );
                  ];
              returns = None;
              fails = None;
              as_ = None;
            };
          State { state = Open };
          Steps.stream_waits;
          Observe
            {
              observe =
                {
                  query = "events";
                  resource = Some (`Assoc [ ("$var", `String "r1") ]);
                  annotation = None;
                  conversation = None;
                  run = None;
                  search = None;
                  filters = None;
                };
              as_ = "a";
            };
          Bus_fetch
            {
              fetch = "browse:events-requested";
              payload =
                Some
                  (`Assoc [ ("resourceId", `Assoc [ ("$var", `String "r1") ]) ]);
              as_ = "f1";
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "browse:events-result");
                    ("correlationId", `Assoc [ ("$var", `String "f1") ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "response",
                            `Assoc
                              [
                                ("events", `List []);
                                ("total", `Int 0);
                                ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                              ] );
                        ] );
                  ];
              turned_away = None;
            };
          Reaches
            {
              reaches = "a";
              state =
                `Assoc [ ("status", `String "ready"); ("value", `List []) ];
            };
          Steps.stream_comes;
          Scopes { scopes = [ `Assoc [ ("$var", `String "r1") ] ] };
          Steps.asks_for_events "told";
          Steps.no_events ~correlation:"told" ();
          Steps.at_rest;
          Backend
            {
              backend = Record;
              with_ =
                Some
                  [
                    ("resource", `Assoc [ ("$var", `String "r1") ]);
                    ("channel", `String "mark:added");
                    ("sequence", `Int 1);
                    ("live", `Bool true);
                  ];
              turned_away = None;
            };
          Bus_fetch
            {
              fetch = "browse:events-requested";
              payload =
                Some
                  (`Assoc [ ("resourceId", `Assoc [ ("$var", `String "r1") ]) ]);
              as_ = "f2";
            };
          Holds
            {
              holds = "a";
              state =
                `Assoc [ ("status", `String "ready"); ("value", `List []) ];
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "browse:events-result");
                    ("correlationId", `Assoc [ ("$var", `String "f2") ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "response",
                            `Assoc
                              [
                                ( "events",
                                  `List
                                    [
                                      `Assoc
                                        [
                                          ("id", `String "event-1");
                                          ("type", `String "mark:added");
                                          ( "timestamp",
                                            `String "2026-01-01T00:00:00.000Z"
                                          );
                                          ( "userId",
                                            `Assoc
                                              [ ("$var", `String "client") ] );
                                          ( "resourceId",
                                            `Assoc [ ("$var", `String "r1") ] );
                                          ("version", `Int 1);
                                          ("payload", `Assoc []);
                                          ( "metadata",
                                            `Assoc
                                              [ ("sequenceNumber", `Int 1) ] );
                                          ( "agent",
                                            `Assoc
                                              [
                                                ("@type", `String "Person");
                                                ( "@id",
                                                  `Assoc
                                                    [
                                                      ("$var", `String "client");
                                                    ] );
                                              ] );
                                        ];
                                    ] );
                                ("total", `Int 1);
                                ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                              ] );
                        ] );
                  ];
              turned_away = None;
            };
          Reaches
            {
              reaches = "a";
              state =
                `Assoc
                  [
                    ("status", `String "ready");
                    ( "value",
                      `List
                        [
                          `Assoc
                            [
                              ("id", `String "event-1");
                              ("type", `String "mark:added");
                              ("timestamp", `String "2026-01-01T00:00:00.000Z");
                              ("userId", `Assoc [ ("$var", `String "client") ]);
                              ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                              ("version", `Int 1);
                              ("payload", `Assoc []);
                              ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                              ( "agent",
                                `Assoc
                                  [
                                    ("@type", `String "Person");
                                    ( "@id",
                                      `Assoc [ ("$var", `String "client") ] );
                                  ] );
                            ];
                        ] );
                  ];
            };
          Backend
            {
              backend = Record;
              with_ =
                Some
                  [
                    ("resource", `Assoc [ ("$var", `String "r2") ]);
                    ("channel", `String "mark:added");
                    ("sequence", `Int 1);
                    ("live", `Bool true);
                  ];
              turned_away = None;
            };
          Quiet { quiet = 400 };
        ];
    }
