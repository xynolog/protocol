open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

(* It lacks its channel, so it names no reader. *)
let refused = `Assoc [ ("payload", `Assoc [ ("resourceId", `String "res-1") ]) ]

let v =
  Author.case Places.Wire "refused-across-handoff"
    {
      about =
        "a frame that names no channel, carried by both streams while a \
         changed subscription is handed from the old to the new, is reported \
         once on the error stream, and the stream goes on to the frame after \
         it. The connection stays open throughout";
      source =
        "contract/TRANSPORT-HTTP.md § Delivering a frame once; \
         contract/TRANSPORT-CONTRACT.md § The transport; \
         definitions/tables/bus/frame_cases.ml; \
         definitions/tables/client/timing.ml lingerMs";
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
              backend = Carry;
              with_ =
                Some
                  [
                    ("frame", refused);
                    ("id", `String "e-5f0c2b1e-7d0b-4c53-9a57-1f2f6a3f8d21");
                  ];
              turned_away = None;
            };
          Carried { carried = "old"; is = refused };
          Carried { carried = "new"; is = refused };
          Error { error = `Assoc [ ("code", `String "error") ] };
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
