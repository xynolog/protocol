open Definitions_examples
open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Wire "resumption"
    {
      about =
        "a stream reopened after a drop resumes each scope from the last \
         persisted event the client delivered on it, a scope on which nothing \
         was recorded from where the gateway said it begins, and what was \
         recorded meanwhile is delivered once, in order";
      source =
        "contract/TRANSPORT-CONTRACT.md § The three classes; \
         contract/TRANSPORT-HTTP.md § Event id and resumption";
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
                    ( "channels",
                      `List
                        [ `String "beckon:sparkle"; `String "bus:resume-gap" ]
                    );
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
                       ( "global",
                         `List
                           [
                             `String "beckon:sparkle"; `String "bus:resume-gap";
                           ] );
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
          Steps.driven "listen" [ ("channel", `String "bus:resume-gap") ];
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
              at = None;
              status = Some 200;
              params = None;
              body =
                Some
                  (`Assoc
                     [
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                       ( "global",
                         `List
                           [
                             `String "beckon:sparkle"; `String "bus:resume-gap";
                           ] );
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
              as_ = None;
              follows = None;
              waited = None;
            };
          Steps.begins ~of_:"r1" 0;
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
                       ( "global",
                         `List
                           [
                             `String "beckon:sparkle"; `String "bus:resume-gap";
                           ] );
                       ( "scoped",
                         `List
                           [
                             `Assoc
                               [
                                 ("scope", `Assoc [ ("$var", `String "r1") ]);
                                 ( "lastEventId",
                                   `Assoc
                                     [
                                       ( "$join",
                                         `List
                                           [
                                             `String "p-";
                                             Steps.variable "r1";
                                             `String "-0";
                                           ] );
                                     ] );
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
          Steps.begins ~of_:"r2" 0;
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
              backend = Record;
              with_ =
                Some
                  [
                    ("resource", `Assoc [ ("$var", `String "r1") ]);
                    ("channel", `String "mark:added");
                    ("sequence", `Int 2);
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
          Backend { backend = Down; with_ = None; turned_away = None };
          State { state = Reconnecting };
          Backend
            {
              backend = Record;
              with_ =
                Some
                  [
                    ("resource", `Assoc [ ("$var", `String "r1") ]);
                    ("channel", `String "mark:added");
                    ("sequence", `Int 3);
                    ("live", `Bool false);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc [ ("$var", `String "recordedAnnotation") ] );
                        ] );
                  ];
              turned_away = None;
            };
          Backend
            {
              backend = Record;
              with_ =
                Some
                  [
                    ("resource", `Assoc [ ("$var", `String "r1") ]);
                    ("channel", `String "mark:added");
                    ("sequence", `Int 4);
                    ("live", `Bool false);
                    ( "payload",
                      `Assoc
                        [
                          ( "annotation",
                            `Assoc [ ("$var", `String "recordedAnnotation") ] );
                        ] );
                  ];
              turned_away = None;
            };
          Backend { backend = Up; with_ = None; turned_away = None };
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
                       ( "global",
                         `List
                           [
                             `String "beckon:sparkle"; `String "bus:resume-gap";
                           ] );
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
                                             `String "-2";
                                           ] );
                                     ] );
                               ];
                             `Assoc
                               [
                                 ("scope", `Assoc [ ("$var", `String "r2") ]);
                                 ( "lastEventId",
                                   `Assoc
                                     [
                                       ( "$join",
                                         `List
                                           [
                                             `String "p-";
                                             Steps.variable "r2";
                                             `String "-0";
                                           ] );
                                     ] );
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
          State { state = Open };
        ];
    }
