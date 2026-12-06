open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/sdk/live" "closed-read"
    {
      about =
        "a one-shot read of a closed client fails as a request of a closed bus \
         does, with no request made (B16)";
      source =
        "contract/CACHE-SEMANTICS.md B16; specs/src/errors/codes.json \
         bus.closed";
      planes = None;
      tier = Some Parity;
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
          Driver
            {
              driver = "close";
              with_ = None;
              returns = None;
              fails = None;
              as_ = None;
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
              fails = Some (`Assoc [ ("code", `String "bus.closed") ]);
              as_ = None;
            };
          Driver
            {
              driver = "fresh";
              with_ =
                Some [ ("query", `Assoc [ ("query", `String "entityTypes") ]) ];
              returns = None;
              fails = Some (`Assoc [ ("code", `String "bus.closed") ]);
              as_ = None;
            };
          Quiet { quiet = 300 };
        ];
    }
