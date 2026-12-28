open Definitions_examples
open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Live "missed-while-down"
    {
      about =
        "what every client hears is lost while the stream is down, so a client \
         whose stream reopens after a drop asks again for what those events \
         feed and it holds: its lists of resources, the resources themselves, \
         the entity types and the tag schemas. What a scope's own events feed \
         it does not ask for: the scope has a position, given by the gateway \
         when the stream first carried it, and what it missed is replayed. A \
         stream handed over for a changed subscription costs a request only \
         for what is held of a resource whose scope it is the first to carry \
         (B13)";
      source =
        "contract/CACHE-SEMANTICS.md B13; definitions/tables/client/refresh.ml \
         reopened";
      planes = None;
      tier = Some Parity;
      telemetry = None;
      steps =
        [
          Let
            {
              let_ =
                [
                  ( "one",
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "one");
                        ("name", `String "one");
                        ("representations", `List []);
                      ] );
                  ( "two",
                    `Assoc
                      [
                        ("@context", `String "https://schema.org/");
                        ("@id", `String "two");
                        ("name", `String "two");
                        ("representations", `List []);
                      ] );
                ];
            };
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
          Observe
            {
              observe =
                {
                  query = "resources";
                  resource = None;
                  annotation = None;
                  conversation = None;
                  run = None;
                  search = None;
                  filters = None;
                };
              as_ = "list";
            };
          Bus_fetch
            {
              fetch = "browse:resources-requested";
              payload = Some (`Assoc []);
              as_ = "f1";
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "browse:resources-result");
                    ("correlationId", `Assoc [ ("$var", `String "f1") ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "response",
                            `Assoc
                              [
                                ("resources", `List []);
                                ("total", `Int 0);
                                ("offset", `Int 0);
                                ("limit", `Int 100);
                              ] );
                        ] );
                  ];
              turned_away = None;
            };
          Reaches
            {
              reaches = "list";
              state =
                `Assoc
                  [
                    ("status", `String "ready");
                    ( "value",
                      `Assoc
                        [
                          ("resources", `List []);
                          ("total", `Int 0);
                          ("offset", `Int 0);
                          ("limit", `Int 100);
                        ] );
                  ];
            };
          Observe
            {
              observe =
                {
                  query = "entityTypes";
                  resource = None;
                  annotation = None;
                  conversation = None;
                  run = None;
                  search = None;
                  filters = None;
                };
              as_ = "types";
            };
          Bus_fetch
            {
              fetch = "browse:entity-types-requested";
              payload = None;
              as_ = "f2";
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "browse:entity-types-result");
                    ("correlationId", `Assoc [ ("$var", `String "f2") ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "response",
                            `Assoc
                              [ ("entityTypes", `List [ `String "Person" ]) ] );
                        ] );
                  ];
              turned_away = None;
            };
          Reaches
            {
              reaches = "types";
              state =
                `Assoc
                  [
                    ("status", `String "ready");
                    ("value", `List [ `String "Person" ]);
                  ];
            };
          Observe
            {
              observe =
                {
                  query = "tagSchemas";
                  resource = None;
                  annotation = None;
                  conversation = None;
                  run = None;
                  search = None;
                  filters = None;
                };
              as_ = "schemas";
            };
          Bus_fetch
            {
              fetch = "browse:tag-schemas-requested";
              payload = None;
              as_ = "f3";
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "browse:tag-schemas-result");
                    ("correlationId", `Assoc [ ("$var", `String "f3") ]);
                    ( "payload",
                      `Assoc
                        [ ("response", `Assoc [ ("tagSchemas", `List []) ]) ] );
                  ];
              turned_away = None;
            };
          Reaches
            {
              reaches = "schemas";
              state =
                `Assoc [ ("status", `String "ready"); ("value", `List []) ];
            };
          Steps.stream_waits;
          Observe
            {
              observe =
                {
                  query = "resource";
                  resource = Some (`Assoc [ ("$var", `String "r1") ]);
                  annotation = None;
                  conversation = None;
                  run = None;
                  search = None;
                  filters = None;
                };
              as_ = "res";
            };
          Bus_fetch
            {
              fetch = "browse:resource-requested";
              payload =
                Some
                  (`Assoc [ ("resourceId", `Assoc [ ("$var", `String "r1") ]) ]);
              as_ = "f4";
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "browse:resource-result");
                    ("correlationId", `Assoc [ ("$var", `String "f4") ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "response",
                            `Assoc
                              [
                                ("resource", `Assoc [ ("$var", `String "one") ]);
                                ("lastSequence", `Int 1);
                              ] );
                        ] );
                  ];
              turned_away = None;
            };
          Reaches
            {
              reaches = "res";
              state =
                `Assoc
                  [
                    ("status", `String "ready");
                    ("value", `Assoc [ ("$var", `String "one") ]);
                  ];
            };
          Steps.stream_comes;
          Steps.carries [ "r1" ];
          Steps.asks_for_resource "told";
          Steps.resource_is ~correlation:"told" "one";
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
              as_ = "marks";
            };
          Bus_fetch
            {
              fetch = "browse:events-requested";
              payload =
                Some
                  (`Assoc [ ("resourceId", `Assoc [ ("$var", `String "r1") ]) ]);
              as_ = "f5";
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "browse:events-result");
                    ("correlationId", `Assoc [ ("$var", `String "f5") ]);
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
              reaches = "marks";
              state =
                `Assoc [ ("status", `String "ready"); ("value", `List []) ];
            };
          Scopes { scopes = [ `Assoc [ ("$var", `String "r1") ] ] };
          Backend { backend = Down; with_ = None; turned_away = None };
          State { state = Reconnecting };
          Backend
            {
              backend = Record;
              with_ =
                Some
                  [
                    ("resource", `Assoc [ ("$var", `String "r2") ]);
                    ("channel", `String "yield:created");
                    ("sequence", `Int 1);
                    ("live", `Bool true);
                    ("unscoped", `Bool true);
                  ];
              turned_away = None;
            };
          Backend
            {
              backend = Record;
              with_ =
                Some
                  [
                    ("resource", `Assoc [ ("$var", `String "r2") ]);
                    ("channel", `String "frame:entity-type-added");
                    ("sequence", `Int 2);
                    ("live", `Bool true);
                    ("unscoped", `Bool true);
                  ];
              turned_away = None;
            };
          Backend { backend = Up; with_ = None; turned_away = None };
          State { state = Open };
          Fetches
            {
              fetches =
                [
                  Bus_fetch
                    {
                      fetch = "browse:resources-requested";
                      payload = Some (`Assoc []);
                      as_ = "g1";
                    };
                  Bus_fetch
                    {
                      fetch = "browse:entity-types-requested";
                      payload = None;
                      as_ = "g2";
                    };
                  Bus_fetch
                    {
                      fetch = "browse:tag-schemas-requested";
                      payload = None;
                      as_ = "g3";
                    };
                  Bus_fetch
                    {
                      fetch = "browse:resource-requested";
                      payload =
                        Some
                          (`Assoc
                             [
                               ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                             ]);
                      as_ = "g4";
                    };
                ];
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "browse:resources-result");
                    ("correlationId", `Assoc [ ("$var", `String "g1") ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "response",
                            `Assoc
                              [
                                ( "resources",
                                  `List [ `Assoc [ ("$var", `String "two") ] ]
                                );
                                ("total", `Int 1);
                                ("offset", `Int 0);
                                ("limit", `Int 100);
                              ] );
                        ] );
                  ];
              turned_away = None;
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "browse:entity-types-result");
                    ("correlationId", `Assoc [ ("$var", `String "g2") ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "response",
                            `Assoc
                              [
                                ( "entityTypes",
                                  `List [ `String "Person"; `String "Place" ] );
                              ] );
                        ] );
                  ];
              turned_away = None;
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "browse:tag-schemas-result");
                    ("correlationId", `Assoc [ ("$var", `String "g3") ]);
                    ( "payload",
                      `Assoc
                        [ ("response", `Assoc [ ("tagSchemas", `List []) ]) ] );
                  ];
              turned_away = None;
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "browse:resource-result");
                    ("correlationId", `Assoc [ ("$var", `String "g4") ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "response",
                            `Assoc
                              [
                                ("resource", `Assoc [ ("$var", `String "one") ]);
                                ("lastSequence", `Int 1);
                              ] );
                        ] );
                  ];
              turned_away = None;
            };
          Reaches
            {
              reaches = "list";
              state =
                `Assoc
                  [
                    ("status", `String "ready");
                    ( "value",
                      `Assoc
                        [
                          ( "resources",
                            `List [ `Assoc [ ("$var", `String "two") ] ] );
                          ("total", `Int 1);
                          ("offset", `Int 0);
                          ("limit", `Int 100);
                        ] );
                  ];
            };
          Reaches
            {
              reaches = "types";
              state =
                `Assoc
                  [
                    ("status", `String "ready");
                    ("value", `List [ `String "Person"; `String "Place" ]);
                  ];
            };
          Scopes { scopes = [ `Assoc [ ("$var", `String "r1") ] ] };
          Quiet { quiet = 400 };
          Steps.stream_waits;
          Observe
            {
              observe =
                {
                  query = "events";
                  resource = Some (`Assoc [ ("$var", `String "r2") ]);
                  annotation = None;
                  conversation = None;
                  run = None;
                  search = None;
                  filters = None;
                };
              as_ = "others";
            };
          Bus_fetch
            {
              fetch = "browse:events-requested";
              payload =
                Some
                  (`Assoc [ ("resourceId", `Assoc [ ("$var", `String "r2") ]) ]);
              as_ = "h1";
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "browse:events-result");
                    ("correlationId", `Assoc [ ("$var", `String "h1") ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "response",
                            `Assoc
                              [
                                ("events", `List []);
                                ("total", `Int 0);
                                ("resourceId", `Assoc [ ("$var", `String "r2") ]);
                              ] );
                        ] );
                  ];
              turned_away = None;
            };
          Reaches
            {
              reaches = "others";
              state =
                `Assoc [ ("status", `String "ready"); ("value", `List []) ];
            };
          Steps.stream_comes;
          Scopes
            {
              scopes =
                [
                  `Assoc [ ("$var", `String "r1") ];
                  `Assoc [ ("$var", `String "r2") ];
                ];
            };
          Steps.asks_for_events ~of_:"r2" "toldOther";
          Steps.no_events ~of_:"r2" ~correlation:"toldOther" ();
          Quiet { quiet = 400 };
          Holds
            {
              holds = "marks";
              state =
                `Assoc [ ("status", `String "ready"); ("value", `List []) ];
            };
        ];
    }
