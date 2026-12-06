open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/sdk/wire" "stream-rate-limited"
    {
      about =
        "a stream refused by a limit is reported and opened again, no sooner \
         than the refusal's Retry-After";
      source =
        "contract/TRANSPORT-CONTRACT.md § Failures; contract/TRANSPORT-HTTP.md \
         § Limits, § Reconnect discipline";
      planes = None;
      tier = None;
      telemetry = None;
      steps =
        [
          Backend
            {
              backend = Refuse;
              with_ =
                Some
                  [
                    ("wire", `String "POST /bus/subscribe");
                    ("status", `Int 429);
                    ("retryAfter", `Int 1);
                    ( "body",
                      `Assoc
                        [
                          ( "error",
                            `String
                              "The principal holds as many streams as it may" );
                          ("code", `String "streams");
                        ] );
                    ("times", `Int 1);
                  ];
              turned_away = None;
            };
          Driver
            {
              driver = "open";
              with_ =
                Some
                  [
                    ("channels", `List [ `String "beckon:focus" ]);
                    ( "timing",
                      `Assoc
                        [ ("reconnectMs", `Int 50); ("lazyRemoveMs", `Int 50) ]
                    );
                  ];
              returns = None;
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "POST /bus/subscribe";
              at = None;
              status = Some 429;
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
              as_ = Some "refused";
              follows = None;
              waited = None;
            };
          Error
            {
              error =
                `Assoc
                  [ ("code", `String "rate-limited"); ("status", `Int 429) ];
            };
          State { state = Reconnecting };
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
              waited = Some "refused";
            };
          State { state = Open };
        ];
    }
