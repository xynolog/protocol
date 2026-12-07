open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Wire "unreachable"
    {
      about =
        "with the gateway unreachable, an emit and a read each fail as \
         unavailable once their attempts are spent, and each is reported on \
         the error stream";
      source =
        "contract/TRANSPORT-CONTRACT.md § Failures; \
         definitions/tables/errors/codes.ml transport; \
         definitions/tables/client/timing.ml emitRetry";
      planes = Some [ In_process ];
      tier = None;
      telemetry = None;
      steps =
        [
          Driver
            {
              driver = "open";
              with_ =
                Some
                  [
                    ("channels", `List [ `String "beckon:focus" ]);
                    ( "timing",
                      `Assoc
                        [
                          ("reconnectMs", `Int 50);
                          ("lazyRemoveMs", `Int 50);
                          ( "emitRetry",
                            `Assoc
                              [
                                ("attempts", `Int 2);
                                ("initialDelayMs", `Int 10);
                                ("maxDelayMs", `Int 10);
                              ] );
                        ] );
                  ];
              returns = None;
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "POST /bus/subscribe";
              at = None;
              status = Some 200;
              params = None;
              body =
                Some
                  (`Assoc
                     [
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                       ("global", `List [ `String "beckon:focus" ]);
                       ("scoped", `List []);
                       ("pendingReplies", `List []);
                     ]);
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          State { state = Open };
          Backend { backend = Down; with_ = None; turned_away = None };
          State { state = Reconnecting };
          Driver
            {
              driver = "emit";
              with_ =
                Some
                  [
                    ("channel", `String "beckon:focus");
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "a-1");
                          ("resourceId", `String "res-1");
                        ] );
                  ];
              returns = None;
              fails = Some (`Assoc [ ("code", `String "unavailable") ]);
              as_ = None;
            };
          Error { error = `Assoc [ ("code", `String "unavailable") ] };
          Driver
            {
              driver = "get";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r1") ]) ];
              returns = None;
              fails = Some (`Assoc [ ("code", `String "unavailable") ]);
              as_ = None;
            };
          Error { error = `Assoc [ ("code", `String "unavailable") ] };
        ];
    }
