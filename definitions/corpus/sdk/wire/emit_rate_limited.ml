open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/sdk/wire" "emit-rate-limited"
    {
      about =
        "an emit refused by a limit is sent again, no sooner than the \
         refusal's Retry-After, and then resolves as if it had never been \
         refused";
      source =
        "contract/TRANSPORT-CONTRACT.md § Emits; contract/TRANSPORT-HTTP.md § \
         Limits; specs/src/client/timing.json emitRetry";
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
                            `String "The principal's emits have used its bucket"
                          );
                          ("code", `String "emit-rate");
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
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "a-1");
                          ("resourceId", `String "res-1");
                        ] );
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
                       ( "payload",
                         `Assoc
                           [
                             ("annotationId", `String "a-1");
                             ("resourceId", `String "res-1");
                           ] );
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                     ]);
              token = None;
              headers = None;
              answer = None;
              as_ = Some "refused";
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
                       ( "payload",
                         `Assoc
                           [
                             ("annotationId", `String "a-1");
                             ("resourceId", `String "res-1");
                           ] );
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                     ]);
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = Some "refused";
            };
          Settles
            {
              settles = "emitted";
              returns = None;
              fails = None;
              abandoned = None;
            };
        ];
    }
