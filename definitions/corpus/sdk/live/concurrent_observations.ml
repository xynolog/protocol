open Definitions_examples
open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Live "concurrent-observations"
    {
      about =
        "two observers that arrive at a key before it has a value cost one \
         request between them, and see the same value (B3); so they do again \
         when the stream first carries the resource's scope";
      source = "contract/CACHE-SEMANTICS.md B3";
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
          Reaches
            { reaches = "a"; state = `Assoc [ ("status", `String "pending") ] };
          Reaches
            { reaches = "b"; state = `Assoc [ ("status", `String "pending") ] };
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
