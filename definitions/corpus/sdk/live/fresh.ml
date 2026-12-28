open Definitions_examples
open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Live "fresh"
    {
      about =
        "a one-shot read always asks: it costs a request though the key has a \
         value, gives its observers the new value too, shares one request with \
         a read made alongside it, and when it fails says so, once, to its \
         caller alone";
      source =
        "contract/CACHE-SEMANTICS.md § Two consumption paths, B14 boundary 1";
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
              as_ = "a";
            };
          Bus_fetch
            {
              fetch = "browse:resource-requested";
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
                    ("channel", `String "browse:resource-result");
                    ("correlationId", `Assoc [ ("$var", `String "f1") ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "response",
                            `Assoc
                              [
                                ("resource", `Assoc [ ("$var", `String "two") ]);
                                ("lastSequence", `Int 1);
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
                    ("value", `Assoc [ ("$var", `String "two") ]);
                  ];
            };
          Steps.stream_comes;
          Steps.carries [ "r1" ];
          Steps.asks_for_resource "told";
          Steps.resource_is ~correlation:"told" "one";
          Steps.shows "a" (Steps.variable "one");
          Driver
            {
              driver = "fresh";
              with_ =
                Some
                  [
                    ( "query",
                      `Assoc
                        [
                          ("query", `String "resource");
                          ("resource", `Assoc [ ("$var", `String "r1") ]);
                        ] );
                  ];
              returns = None;
              fails = None;
              as_ = Some "x";
            };
          Driver
            {
              driver = "fresh";
              with_ =
                Some
                  [
                    ( "query",
                      `Assoc
                        [
                          ("query", `String "resource");
                          ("resource", `Assoc [ ("$var", `String "r1") ]);
                        ] );
                  ];
              returns = None;
              fails = None;
              as_ = Some "y";
            };
          Bus_fetch
            {
              fetch = "browse:resource-requested";
              payload =
                Some
                  (`Assoc [ ("resourceId", `Assoc [ ("$var", `String "r1") ]) ]);
              as_ = "f2";
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "browse:resource-result");
                    ("correlationId", `Assoc [ ("$var", `String "f2") ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "response",
                            `Assoc
                              [
                                ("resource", `Assoc [ ("$var", `String "two") ]);
                                ("lastSequence", `Int 1);
                              ] );
                        ] );
                  ];
              turned_away = None;
            };
          Settles
            {
              settles = "x";
              returns =
                Some (`Assoc [ ("value", `Assoc [ ("$var", `String "two") ]) ]);
              fails = None;
              abandoned = None;
            };
          Settles
            {
              settles = "y";
              returns =
                Some (`Assoc [ ("value", `Assoc [ ("$var", `String "two") ]) ]);
              fails = None;
              abandoned = None;
            };
          Reaches
            {
              reaches = "a";
              state =
                `Assoc
                  [
                    ("status", `String "ready");
                    ("value", `Assoc [ ("$var", `String "two") ]);
                  ];
            };
          Driver
            {
              driver = "fresh";
              with_ =
                Some
                  [
                    ( "query",
                      `Assoc
                        [
                          ("query", `String "resource");
                          ("resource", `Assoc [ ("$var", `String "r1") ]);
                        ] );
                  ];
              returns = None;
              fails = None;
              as_ = Some "z";
            };
          Bus_fetch
            {
              fetch = "browse:resource-requested";
              payload =
                Some
                  (`Assoc [ ("resourceId", `Assoc [ ("$var", `String "r1") ]) ]);
              as_ = "f3";
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "browse:resource-failed");
                    ("correlationId", `Assoc [ ("$var", `String "f3") ]);
                    ("payload", `Assoc [ ("message", `String "it went wrong") ]);
                  ];
              turned_away = None;
            };
          Settles
            {
              settles = "z";
              returns = None;
              fails = Some (`Assoc [ ("code", `String "bus.rejected") ]);
              abandoned = None;
            };
          Quiet { quiet = 300 };
          Holds
            {
              holds = "a";
              state =
                `Assoc
                  [
                    ("status", `String "ready");
                    ("value", `Assoc [ ("$var", `String "two") ]);
                  ];
            };
        ];
    }
