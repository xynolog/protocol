open Definitions_examples
open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Live "keys-are-independent"
    {
      about =
        "one key failing leaves another untouched: each has its own requests, \
         its own retry and its own state (B10). When the stream first carries \
         their resources' scopes, the failed one is asked for again as the \
         other is (B20)";
      source = "contract/CACHE-SEMANTICS.md B10";
      planes = None;
      tier = Some Parity;
      telemetry = None;
      steps =
        [
          Let
            {
              let_ =
                [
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
          Let { let_ = [ ("one", Steps.named "one") ] };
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
          Observe
            {
              observe =
                {
                  query = "resource";
                  resource = Some (`Assoc [ ("$var", `String "r2") ]);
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
                  (`Assoc [ ("resourceId", `Assoc [ ("$var", `String "r2") ]) ]);
              as_ = "g1";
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
          Holds
            { holds = "b"; state = `Assoc [ ("status", `String "pending") ] };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "browse:resource-result");
                    ("correlationId", `Assoc [ ("$var", `String "g1") ]);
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
          Holds
            {
              holds = "a";
              state =
                `Assoc
                  [
                    ("status", `String "failed");
                    ("error", `Assoc [ ("code", `String "bus.rejected") ]);
                  ];
            };
          Quiet { quiet = 300 };
          Steps.stream_comes;
          Steps.carries [ "r1"; "r2" ];
          Fetches
            {
              fetches =
                [
                  Bus_fetch
                    {
                      fetch = "browse:resource-requested";
                      payload =
                        Some (`Assoc [ ("resourceId", Steps.variable "r1") ]);
                      as_ = "told";
                    };
                  Bus_fetch
                    {
                      fetch = "browse:resource-requested";
                      payload =
                        Some (`Assoc [ ("resourceId", Steps.variable "r2") ]);
                      as_ = "toldOther";
                    };
                ];
            };
          Steps.resource_is ~correlation:"told" "one";
          Steps.resource_is ~correlation:"toldOther" "two";
          Steps.shows "a" (Steps.variable "one");
          Quiet { quiet = 300 };
        ];
    }
