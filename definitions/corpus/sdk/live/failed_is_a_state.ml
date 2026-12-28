open Definitions_examples
open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Live "failed-is-a-state"
    {
      about =
        "when the retry fails too, a key with no value is failed: a state its \
         observers are given, on a stream that lives on; an observer arriving \
         starts over, and every observer of the key is pending again, then \
         ready (B15)";
      source = "contract/CACHE-SEMANTICS.md B15";
      planes = None;
      tier = Some Fleet;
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
                    ("channel", `String "browse:resource-failed");
                    ("correlationId", `Assoc [ ("$var", `String "f1") ]);
                    ("payload", `Assoc [ ("message", `String "it went wrong") ]);
                  ];
              turned_away = None;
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
                    ("channel", `String "browse:resource-failed");
                    ("correlationId", `Assoc [ ("$var", `String "f2") ]);
                    ("payload", `Assoc [ ("message", `String "it went wrong") ]);
                  ];
              turned_away = None;
            };
          Reaches
            {
              reaches = "a";
              state =
                `Assoc
                  [
                    ("status", `String "failed");
                    ("error", `Assoc [ ("code", `String "bus.rejected") ]);
                  ];
            };
          Quiet { quiet = 300 };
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
              as_ = "f3";
            };
          Holds
            { holds = "a"; state = `Assoc [ ("status", `String "pending") ] };
          Holds
            { holds = "b"; state = `Assoc [ ("status", `String "pending") ] };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "browse:resource-result");
                    ("correlationId", `Assoc [ ("$var", `String "f3") ]);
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
          Reaches
            {
              reaches = "b";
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
          Quiet { quiet = 300 };
        ];
    }
