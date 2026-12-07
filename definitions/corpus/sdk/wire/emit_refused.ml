open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Wire "emit-refused"
    {
      about =
        "an emit the gateway refuses outright fails with that refusal's code, \
         is reported on the error stream, and is not sent again";
      source =
        "contract/TRANSPORT-CONTRACT.md § Emits; contract/TRANSPORT-HTTP.md § \
         Emitting; definitions/tables/retry/rules.ml; \
         definitions/tables/errors/codes.ml";
      planes = None;
      tier = None;
      telemetry = None;
      steps =
        [
          Backend
            {
              backend = Listen;
              with_ =
                Some
                  [
                    ("channels", `List [ `String "browse:resource-requested" ]);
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
          Driver
            {
              driver = "emit";
              with_ =
                Some
                  [
                    ("channel", `String "browse:resource-requested");
                    ( "payload",
                      `Assoc
                        [ ("resourceId", `Assoc [ ("$var", `String "r1") ]) ] );
                    ( "correlationId",
                      `Assoc
                        [
                          ( "$join",
                            `List
                              [
                                `String "claim-";
                                `Assoc [ ("$var", `String "r1") ];
                              ] );
                        ] );
                  ];
              returns = None;
              fails = None;
              as_ = None;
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
                       ("channel", `String "browse:resource-requested");
                       ( "payload",
                         `Assoc
                           [ ("resourceId", `Assoc [ ("$var", `String "r1") ]) ]
                       );
                       ( "correlationId",
                         `Assoc
                           [
                             ( "$join",
                               `List
                                 [
                                   `String "claim-";
                                   `Assoc [ ("$var", `String "r1") ];
                                 ] );
                           ] );
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                     ]);
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Driver
            {
              driver = "emit";
              with_ =
                Some
                  [
                    ("channel", `String "browse:resource-requested");
                    ( "payload",
                      `Assoc
                        [ ("resourceId", `Assoc [ ("$var", `String "r1") ]) ] );
                    ( "correlationId",
                      `Assoc
                        [
                          ( "$join",
                            `List
                              [
                                `String "claim-";
                                `Assoc [ ("$var", `String "r1") ];
                              ] );
                        ] );
                  ];
              returns = None;
              fails =
                Some
                  (`Assoc [ ("code", `String "conflict"); ("status", `Int 409) ]);
              as_ = None;
            };
          Wire
            {
              wire = "POST /bus/emit";
              at = None;
              status = Some 409;
              params = None;
              body =
                Some
                  (`Assoc
                     [
                       ("channel", `String "browse:resource-requested");
                       ( "payload",
                         `Assoc
                           [ ("resourceId", `Assoc [ ("$var", `String "r1") ]) ]
                       );
                       ( "correlationId",
                         `Assoc
                           [
                             ( "$join",
                               `List
                                 [
                                   `String "claim-";
                                   `Assoc [ ("$var", `String "r1") ];
                                 ] );
                           ] );
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                     ]);
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Error
            {
              error =
                `Assoc [ ("code", `String "conflict"); ("status", `Int 409) ];
            };
        ];
    }
