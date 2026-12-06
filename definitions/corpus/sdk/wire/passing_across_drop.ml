open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/sdk/wire" "passing-across-drop"
    {
      about =
        "a frame with neither a position nor a correlationId that is published \
         while the stream is down is lost: the stream that reopens does not \
         carry it, and the client delivers what came before and after";
      source = "contract/TRANSPORT-CONTRACT.md § The three classes";
      planes = None;
      tier = None;
      telemetry = None;
      steps =
        [
          Let { let_ = [ ("lost", `String "ann-published-while-down") ] };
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
              driver = "listen";
              with_ = Some [ ("channel", `String "beckon:sparkle") ];
              returns = None;
              fails = None;
              as_ = None;
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "beckon:sparkle");
                    ( "payload",
                      `Assoc
                        [ ("annotationId", `Assoc [ ("$var", `String "a1") ]) ]
                    );
                  ];
              turned_away = None;
            };
          Frame
            {
              frame = "beckon:sparkle";
              is =
                `Assoc
                  [
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `Assoc [ ("$var", `String "a1") ]);
                          ("_userId", `Assoc [ ("$var", `String "participant") ]);
                          ( "_roles",
                            `Assoc [ ("$var", `String "participantRoles") ] );
                        ] );
                  ];
            };
          Backend { backend = Down; with_ = None; turned_away = None };
          State { state = Reconnecting };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "beckon:sparkle");
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `Assoc [ ("$var", `String "lost") ]);
                        ] );
                  ];
              turned_away = None;
            };
          Backend { backend = Up; with_ = None; turned_away = None };
          Wire
            {
              wire = "POST /bus/subscribe";
              at = Some Live;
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
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "beckon:sparkle");
                    ( "payload",
                      `Assoc
                        [ ("annotationId", `Assoc [ ("$var", `String "a2") ]) ]
                    );
                  ];
              turned_away = None;
            };
          Frame
            {
              frame = "beckon:sparkle";
              is =
                `Assoc
                  [
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `Assoc [ ("$var", `String "a2") ]);
                          ("_userId", `Assoc [ ("$var", `String "participant") ]);
                          ( "_roles",
                            `Assoc [ ("$var", `String "participantRoles") ] );
                        ] );
                  ];
            };
        ];
    }
