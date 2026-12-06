open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/sdk/wire" "request-credential-limit-refused-twice"
    {
      about =
        "one of the gateway's own operations refused 429 refusal-rate is \
         renewed, not waited out; refused again, it fails as unauthorized with \
         its 429, never as rate-limited, is reported, and is not sent a third \
         time";
      source =
        "contract/TRANSPORT-CONTRACT.md § A refused credential; \
         specs/src/components/schemas/LimitRefusal.json";
      planes = None;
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
                        [ ("reconnectMs", `Int 50); ("lazyRemoveMs", `Int 50) ]
                    );
                    ( "renewals",
                      `List
                        [
                          `Assoc [ ("$var", `String "token2") ];
                          `String "never-asked";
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
              token = Some (`Assoc [ ("$var", `String "token") ]);
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          State { state = Open };
          Backend
            {
              backend = Refuse;
              with_ =
                Some
                  [
                    ("wire", `String "GET /api/users/me");
                    ("status", `Int 429);
                    ("retryAfter", `Int 1);
                    ( "body",
                      `Assoc
                        [
                          ( "error",
                            `String
                              "The requests this holder has had refused have \
                               used their allowance" );
                          ("code", `String "refusal-rate");
                        ] );
                    ("times", `Int 2);
                  ];
              turned_away = None;
            };
          Driver
            {
              driver = "current-user";
              with_ = None;
              returns = None;
              fails =
                Some
                  (`Assoc
                     [ ("code", `String "unauthorized"); ("status", `Int 429) ]);
              as_ = None;
            };
          Wire
            {
              wire = "GET /api/users/me";
              at = None;
              status = Some 429;
              params = None;
              body = None;
              token = Some (`Assoc [ ("$var", `String "token") ]);
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Wire
            {
              wire = "GET /api/users/me";
              at = None;
              status = Some 429;
              params = None;
              body = None;
              token = Some (`Assoc [ ("$var", `String "token2") ]);
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Error
            {
              error =
                `Assoc
                  [ ("code", `String "unauthorized"); ("status", `Int 429) ];
            };
          Quiet { quiet = 300 };
        ];
    }
