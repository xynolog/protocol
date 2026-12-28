open Definitions_examples
open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Live "reconnect"
    {
      about =
        "a stream that drops and reopens costs no request for what a scope's \
         own events feed: they are replayed from where the client left off, \
         and what it observes keeps its value (B13)";
      source = "contract/CACHE-SEMANTICS.md B13";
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
          Backend { backend = Cut; with_ = None; turned_away = None };
          State { state = Reconnecting };
          State { state = Open };
          Scopes { scopes = [ `Assoc [ ("$var", `String "r1") ] ] };
          Quiet { quiet = 400 };
          Holds
            {
              holds = "a";
              state =
                `Assoc [ ("status", `String "ready"); ("value", `List []) ];
            };
        ];
    }
