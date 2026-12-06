open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/sdk/wire" "emit-counted"
    {
      about =
        "an emit carries its channel, payload and scope beside the client's \
         id, and resolves with the count of subscribers the gateway reports";
      source =
        "contract/TRANSPORT-CONTRACT.md § Emits; contract/TRANSPORT-HTTP.md § \
         Emitting; BusEmitRequest, BusEmitAccepted";
      planes = Some [ In_process ];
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
                    ("channels", `List [ `String "beckon:focus" ]);
                    ("scope", `Assoc [ ("$var", `String "r1") ]);
                  ];
              turned_away = None;
            };
          Driver
            {
              driver = "open";
              with_ =
                Some
                  [
                    ("channels", `List [ `String "beckon:sparkle" ]);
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
                       ("global", `List [ `String "beckon:sparkle" ]);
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
                    ("channel", `String "beckon:focus");
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "a-1");
                          ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                        ] );
                    ("scope", `Assoc [ ("$var", `String "r1") ]);
                  ];
              returns = Some (`Assoc [ ("subscribers", `Int 1) ]);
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
                       ( "payload",
                         `Assoc
                           [
                             ("annotationId", `String "a-1");
                             ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                           ] );
                       ("scope", `Assoc [ ("$var", `String "r1") ]);
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                     ]);
              token = Some (`Assoc [ ("$var", `String "token") ]);
              headers = None;
              answer = Some (`Assoc [ ("subscribers", `Int 1) ]);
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
                    ("channel", `String "beckon:focus");
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "a-2");
                          ("resourceId", `Assoc [ ("$var", `String "r2") ]);
                        ] );
                    ("scope", `Assoc [ ("$var", `String "r2") ]);
                  ];
              returns = Some (`Assoc [ ("subscribers", `Int 0) ]);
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
                       ( "payload",
                         `Assoc
                           [
                             ("annotationId", `String "a-2");
                             ("resourceId", `Assoc [ ("$var", `String "r2") ]);
                           ] );
                       ("scope", `Assoc [ ("$var", `String "r2") ]);
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                     ]);
              token = None;
              headers = None;
              answer = Some (`Assoc [ ("subscribers", `Int 0) ]);
              as_ = None;
              follows = None;
              waited = None;
            };
        ];
    }
