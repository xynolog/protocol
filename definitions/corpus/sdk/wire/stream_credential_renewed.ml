open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/sdk/wire" "stream-credential-renewed"
    {
      about =
        "a stream refused 401 is reported as unauthorized, asks the client's \
         refresher once, and opens with the token it gives";
      source =
        "contract/TRANSPORT-CONTRACT.md § A refused credential; \
         specs/src/components/schemas/LimitRefusal.json";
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
                    ("status", `Int 401);
                    ( "headers",
                      `Assoc
                        [
                          ( "WWW-Authenticate",
                            `String
                              "Bearer error=\"invalid_token\", \
                               resource_metadata=\"http://gateway.test/.well-known/oauth-protected-resource\""
                          );
                        ] );
                    ("body", `Assoc [ ("error", `String "Invalid token") ]);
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
              status = Some 401;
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
          Error
            {
              error =
                `Assoc
                  [ ("code", `String "unauthorized"); ("status", `Int 401) ];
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
              token = Some (`Assoc [ ("$var", `String "token2") ]);
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          State { state = Open };
          Quiet { quiet = 300 };
        ];
    }
