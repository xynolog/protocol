open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/sdk/wire" "passing-across-handoff"
    {
      about =
        "a frame with neither a position nor a correlationId that is published \
         while a changed subscription is handed from the old stream to the new \
         is carried by both under the one id it was published with, and the \
         client delivers it once. The connection stays open throughout";
      source =
        "contract/TRANSPORT-CONTRACT.md § The three classes; \
         contract/TRANSPORT-HTTP.md § Delivering a frame once; \
         specs/src/client/timing.json lingerMs";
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
                    ("channels", `List [ `String "beckon:sparkle" ]);
                    ( "timing",
                      `Assoc
                        [
                          ("reconnectMs", `Int 50);
                          ("lazyRemoveMs", `Int 50);
                          ("lingerMs", `Int 5000);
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
                       ("global", `List [ `String "beckon:sparkle" ]);
                       ("scoped", `List []);
                       ("pendingReplies", `List []);
                     ]);
              token = None;
              headers = None;
              answer = None;
              as_ = Some "old";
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
          Driver
            {
              driver = "subscribe-resource";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r1") ]) ];
              returns = None;
              fails = None;
              as_ = None;
            };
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
                       ( "scoped",
                         `List
                           [
                             `Assoc
                               [
                                 ("scope", `Assoc [ ("$var", `String "r1") ]);
                                 ( "channels",
                                   `Assoc
                                     [
                                       ("$var", `String "resourceScopedChannels");
                                     ] );
                               ];
                           ] );
                       ("pendingReplies", `List []);
                     ]);
              token = None;
              headers = None;
              answer = None;
              as_ = Some "new";
              follows = None;
              waited = None;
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
          Carried
            {
              carried = "old";
              is =
                `Assoc
                  [
                    ("channel", `String "beckon:sparkle");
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
          Carried
            {
              carried = "new";
              is =
                `Assoc
                  [
                    ("channel", `String "beckon:sparkle");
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
          Stays { stays = Open };
        ];
    }
