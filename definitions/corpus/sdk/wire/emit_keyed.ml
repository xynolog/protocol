open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/sdk/wire" "emit-keyed"
    {
      about =
        "every emit carries an Idempotency-Key: one of its own, never another \
         emit's, and the same on each attempt made again inside emitRetry";
      source =
        "contract/TRANSPORT-HTTP.md § Emitting; \
         specs/src/paths/emit-on-bus.json";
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
                    ("status", `Int 503);
                    ( "body",
                      `Assoc
                        [
                          ( "error",
                            `String "The signal plane's broker is not connected"
                          );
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
              as_ = Some "first";
            };
          Wire
            {
              wire = "POST /bus/emit";
              at = None;
              status = Some 503;
              params = None;
              body =
                Some
                  (`Assoc
                     [
                       ("channel", `String "beckon:focus");
                       ("payload", `Assoc [ ("resourceId", `String "res-1") ]);
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                     ]);
              token = None;
              headers =
                Some
                  [
                    ( "Idempotency-Key",
                      `Assoc [ ("$fresh", `String "firstKey") ] );
                  ];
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
              token = None;
              headers =
                Some
                  [
                    ("Idempotency-Key", `Assoc [ ("$var", `String "firstKey") ]);
                  ];
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Settles
            {
              settles = "first";
              returns = None;
              fails = None;
              abandoned = None;
            };
          Driver
            {
              driver = "emit";
              with_ =
                Some
                  [
                    ("channel", `String "beckon:focus");
                    ("payload", `Assoc [ ("resourceId", `String "res-2") ]);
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
                       ("channel", `String "beckon:focus");
                       ("payload", `Assoc [ ("resourceId", `String "res-2") ]);
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                     ]);
              token = None;
              headers =
                Some
                  [
                    ( "Idempotency-Key",
                      `Assoc [ ("$fresh", `String "secondKey") ] );
                  ];
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Quiet { quiet = 300 };
        ];
    }
