open Definitions_examples
open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Live "rehydration"
    {
      about =
        "a client that persists its cache gives a returning observer the value \
         it had at once, never pending, and asks once more to make sure of it \
         (B17, B18)";
      source = "contract/CACHE-SEMANTICS.md B17, B18";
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
                    ("persist", `Bool true);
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
                                ("resource", `Assoc [ ("$var", `String "one") ]);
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
                    ("value", `Assoc [ ("$var", `String "one") ]);
                  ];
            };
          Driver
            {
              driver = "close";
              with_ = None;
              returns = None;
              fails = None;
              as_ = None;
            };
          Completes { completes = "a" };
          State { state = Closed };
          Steps.stream_comes;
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
                    ("persist", `Bool true);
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
              as_ = "b";
            };
          Bus_fetch
            {
              fetch = "browse:resource-requested";
              payload =
                Some
                  (`Assoc [ ("resourceId", `Assoc [ ("$var", `String "r1") ]) ]);
              as_ = "f2";
            };
          Holds
            {
              holds = "b";
              state =
                `Assoc
                  [
                    ("status", `String "ready");
                    ("value", `Assoc [ ("$var", `String "one") ]);
                  ];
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
          Reaches
            {
              reaches = "b";
              state =
                `Assoc
                  [
                    ("status", `String "ready");
                    ("value", `Assoc [ ("$var", `String "two") ]);
                  ];
            };
          Quiet { quiet = 300 };
        ];
    }
