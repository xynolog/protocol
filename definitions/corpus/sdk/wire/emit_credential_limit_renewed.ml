open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/sdk/wire" "emit-credential-limit-renewed"
    {
      about =
        "an emit refused 429 refusal-rate is a refused credential, not a \
         limit: it is sent again at once with the renewed token, not after \
         Retry-After with the refused one, and settles with nothing reported";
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
                    ("wire", `String "POST /bus/emit");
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
                    ("times", `Int 1);
                  ];
              turned_away = None;
            };
          Driver
            {
              driver = "emit";
              with_ =
                Some
                  [
                    ("channel", `String "beckon:focus");
                    ("payload", `Assoc [ ("resourceId", `String "res-1") ]);
                  ];
              returns = None;
              fails = None;
              as_ = Some "emitted";
            };
          Wire
            {
              wire = "POST /bus/emit";
              at = None;
              status = Some 429;
              params = None;
              body =
                Some
                  (`Assoc
                     [
                       ("channel", `String "beckon:focus");
                       ("payload", `Assoc [ ("resourceId", `String "res-1") ]);
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                     ]);
              token = Some (`Assoc [ ("$var", `String "token") ]);
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Wire
            {
              wire = "POST /bus/emit";
              at = None;
              status = Some 202;
              params = None;
              body =
                Some
                  (`Assoc
                     [
                       ("channel", `String "beckon:focus");
                       ("payload", `Assoc [ ("resourceId", `String "res-1") ]);
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                     ]);
              token = Some (`Assoc [ ("$var", `String "token2") ]);
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Settles
            {
              settles = "emitted";
              returns = None;
              fails = None;
              abandoned = None;
            };
          Quiet { quiet = 300 };
        ];
    }
