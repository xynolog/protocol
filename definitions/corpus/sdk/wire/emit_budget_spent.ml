open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/sdk/wire" "emit-budget-spent"
    {
      about =
        "an emit refused by a limit on every attempt its budget allows fails \
         as rate-limited, each attempt having waited the last refusal's \
         Retry-After";
      source =
        "contract/TRANSPORT-CONTRACT.md § Emits; contract/TRANSPORT-HTTP.md § \
         Emitting; specs/src/client/timing.json emitRetry";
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
                    ("times", `Int 4);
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
              as_ = Some "first";
              follows = None;
              waited = None;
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
              as_ = Some "second";
              follows = None;
              waited = Some "first";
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
              as_ = Some "third";
              follows = None;
              waited = Some "second";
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
              as_ = None;
              follows = None;
              waited = Some "third";
            };
          Settles
            {
              settles = "emitted";
              returns = None;
              fails =
                Some
                  (`Assoc
                     [ ("code", `String "rate-limited"); ("status", `Int 429) ]);
              abandoned = None;
            };
          Error
            {
              error =
                `Assoc
                  [ ("code", `String "rate-limited"); ("status", `Int 429) ];
            };
        ];
    }
