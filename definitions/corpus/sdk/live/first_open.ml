open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Live "first-open"
    {
      about =
        "observers that arrive before the stream has first opened wait for it, \
         and cost one request each when it does: the first open is not a \
         reopening, and nothing is asked for twice (B13)";
      source =
        "contract/CACHE-SEMANTICS.md B13; definitions/tables/client/refresh.ml \
         reopened";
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
                          `String "browse:resources-requested";
                          `String "browse:entity-types-requested";
                        ] );
                  ];
              turned_away = None;
            };
          Backend
            {
              backend = Hold;
              with_ = Some [ ("wire", `String "POST /bus/subscribe") ];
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
          Holds
            { holds = "list"; state = `Assoc [ ("status", `String "pending") ] };
          Backend { backend = Release; with_ = None; turned_away = None };
          State { state = Open };
          Fetches
            {
              fetches =
                [
                  Bus_fetch
                    {
                      fetch = "browse:resources-requested";
                      payload = Some (`Assoc []);
                      as_ = "f1";
                    };
                  Bus_fetch
                    {
                      fetch = "browse:entity-types-requested";
                      payload = None;
                      as_ = "f2";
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
          Quiet { quiet = 400 };
        ];
    }
