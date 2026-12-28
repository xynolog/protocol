open Definitions_examples
open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Wire "dedup-window"
    {
      about =
        "a client remembers the ids of the last seenEventIdsCount events it \
         delivered: a new stream that replays that many events the old one \
         already carried delivers none of them a second time";
      source =
        "contract/TRANSPORT-CONTRACT.md § The three classes; \
         contract/TRANSPORT-HTTP.md § Delivering a frame once; \
         definitions/tables/client/timing.ml seenEventIdsCount";
      planes = None;
      tier = None;
      telemetry = None;
      steps =
        [
          Let
            {
              let_ =
                [
                  ( "recordedAnnotation",
                    `Assoc
                      [
                        ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                        ("type", `String "Annotation");
                        ("id", `Assoc [ ("$var", `String "a1") ]);
                        ("motivation", `String "highlighting");
                        ( "target",
                          `Assoc
                            [ ("source", `Assoc [ ("$var", `String "r1") ]) ] );
                        ("created", `String "2026-01-01T00:00:00.000Z");
                      ] );
                ];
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
                        [
                          ("reconnectMs", `Int 50);
                          ("lazyRemoveMs", `Int 50);
                          ("lingerMs", `Int 50);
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
              as_ = None;
              follows = None;
              waited = None;
            };
          State { state = Open };
          Driver
            {
              driver = "listen";
              with_ = Some [ ("channel", `String "mark:added") ];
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
          Driver
            {
              driver = "subscribe-resource";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r2") ]) ];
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
                             `Assoc
                               [
                                 ("scope", `Assoc [ ("$var", `String "r2") ]);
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
              as_ = None;
              follows = None;
              waited = None;
            };
          Backend
            {
              backend = Record;
              with_ =
                Some
                  [
                    ("resource", `Assoc [ ("$var", `String "r1") ]);
                    ("channel", `String "mark:added");
                    ("sequence", `Int 1);
                    ("live", `Bool true);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc [ ("$var", `String "recordedAnnotation") ] );
                        ] );
                  ];
              turned_away = None;
            };
          Frame
            {
              frame = "mark:added";
              is =
                `Assoc
                  [
                    ("payload", `Assoc [ ("$var", `String "_") ]);
                    ("scope", `Assoc [ ("$var", `String "r1") ]);
                  ];
            };
          Backend
            {
              backend = Hold;
              with_ = Some [ ("wire", `String "POST /bus/subscribe") ];
              turned_away = None;
            };
          Driver
            {
              driver = "release-resource";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r2") ]) ];
              returns = None;
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "POST /bus/subscribe";
              at = Some Arrival;
              status = None;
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
                                 ( "lastEventId",
                                   `Assoc
                                     [
                                       ( "$join",
                                         `List
                                           [
                                             `String "p-";
                                             `Assoc [ ("$var", `String "r1") ];
                                             `String "-1";
                                           ] );
                                     ] );
                               ];
                           ] );
                       ("pendingReplies", `List []);
                     ]);
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Backend
            {
              backend = Record;
              with_ =
                Some
                  [
                    ("resource", `Assoc [ ("$var", `String "r1") ]);
                    ("channel", `String "mark:added");
                    ("sequence", `Int 2);
                    ("live", `Bool true);
                    ("count", `Int 512);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc [ ("$var", `String "recordedAnnotation") ] );
                        ] );
                  ];
              turned_away = None;
            };
          Frames { frames = "mark:added"; count = 512 };
          Backend { backend = Release; with_ = None; turned_away = None };
          Steps.carries [ "r1" ];
          Backend
            {
              backend = Record;
              with_ =
                Some
                  [
                    ("resource", `Assoc [ ("$var", `String "r1") ]);
                    ("channel", `String "mark:added");
                    ("sequence", `Int 514);
                    ("live", `Bool true);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc [ ("$var", `String "recordedAnnotation") ] );
                        ] );
                  ];
              turned_away = None;
            };
          Frame
            {
              frame = "mark:added";
              is =
                `Assoc
                  [
                    ("payload", `Assoc [ ("$var", `String "_") ]);
                    ("scope", `Assoc [ ("$var", `String "r1") ]);
                  ];
            };
          Stays { stays = Open };
        ];
    }
