open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Worker "malformed-params"
    {
      about =
        "a claimed job whose params are not its job type's is never run: the \
         worker emits no job:start, fails it at once as deterministic with the \
         params' first fault, and goes on claiming";
      source = "contract/WORKER-CONTRACT.md § The claimed record";
      planes = None;
      tier = None;
      telemetry = None;
      steps =
        [
          Let
            {
              let_ =
                [
                  ( "accepts",
                    `List
                      [
                        `Assoc
                          [
                            ("jobType", `String "mark");
                            ( "params",
                              `Assoc [ ("motivation", `String "highlighting") ]
                            );
                          ];
                        `Assoc
                          [
                            ("jobType", `String "yield");
                            ("params", `Assoc [ ("yields", `String "resource") ]);
                          ];
                      ] );
                ];
            };
          Let
            {
              let_ =
                [
                  ( "untitled",
                    `Assoc
                      [
                        ("status", `String "running");
                        ( "metadata",
                          `Assoc
                            [
                              ("id", `String "job-1");
                              ("type", `String "yield");
                              ("userId", `Assoc [ ("$var", `String "client") ]);
                              ("created", `String "2026-01-01T00:00:00.000Z");
                              ("revision", `Int 2);
                              ("retryCount", `Int 0);
                              ("maxRetries", `Int 3);
                            ] );
                        ( "params",
                          `Assoc
                            [
                              ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                              ("yields", `String "resource");
                              ("storageUri", `String "file://generated/one.md");
                              ( "context",
                                `Assoc
                                  [
                                    ( "focus",
                                      `Assoc
                                        [
                                          ("kind", `String "resource");
                                          ( "resource",
                                            `Assoc
                                              [
                                                ( "@context",
                                                  `String "https://schema.org/"
                                                );
                                                ( "@id",
                                                  `Assoc
                                                    [ ("$var", `String "r1") ]
                                                );
                                                ("name", `String "one");
                                                ("representations", `List []);
                                              ] );
                                        ] );
                                    ( "graph",
                                      `Assoc
                                        [
                                          ("nodes", `List []);
                                          ("edges", `List []);
                                        ] );
                                    ("metadata", `Assoc []);
                                  ] );
                            ] );
                        ("startedAt", `String "2026-01-01T00:00:01.000Z");
                        ("progress", `Assoc []);
                      ] );
                ];
            };
          Let
            {
              let_ =
                [
                  ( "wordy",
                    `Assoc
                      [
                        ("status", `String "running");
                        ( "metadata",
                          `Assoc
                            [
                              ("id", `String "job-2");
                              ("type", `String "mark");
                              ("userId", `Assoc [ ("$var", `String "client") ]);
                              ("created", `String "2026-01-01T00:00:00.000Z");
                              ("revision", `Int 4);
                              ("retryCount", `Int 1);
                              ("maxRetries", `Int 3);
                            ] );
                        ( "params",
                          `Assoc
                            [
                              ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                              ("motivation", `String "highlighting");
                              ("density", `String "many");
                            ] );
                        ("startedAt", `String "2026-01-01T00:00:01.000Z");
                        ("progress", `Assoc []);
                      ] );
                ];
            };
          Backend
            {
              backend = Listen;
              with_ = Some [ ("channels", `List [ `String "job:claim" ]) ];
              turned_away = None;
            };
          Driver
            {
              driver = "open";
              with_ =
                Some
                  [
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
                             `String "job:cancel-requested";
                             `String "job:claim-failed";
                             `String "job:claimed";
                             `String "job:queued";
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
              driver = "claim";
              with_ =
                Some [ ("accepts", `Assoc [ ("$var", `String "accepts") ]) ];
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
                       ("channel", `String "job:claim");
                       ( "payload",
                         `Assoc
                           [
                             ("accepts", `Assoc [ ("$var", `String "accepts") ]);
                           ] );
                       ("correlationId", `Assoc [ ("$var", `String "c1") ]);
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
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
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "job:claimed");
                    ("correlationId", `Assoc [ ("$var", `String "c1") ]);
                    ( "payload",
                      `Assoc
                        [
                          ("response", `Assoc [ ("$var", `String "untitled") ]);
                        ] );
                  ];
              turned_away = None;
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
                       ("channel", `String "job:fail");
                       ( "payload",
                         `Assoc
                           [
                             ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                             ("jobId", `String "job-1");
                             ("jobType", `String "yield");
                             ("attempt", `Int 1);
                             ( "error",
                               `String
                                 "the params of a `yield` job are not \
                                  `GenerationJobParams`'s: it has no `title`" );
                             ("failureClass", `String "deterministic");
                             ("willRetry", `Bool false);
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
                       ("channel", `String "job:claim");
                       ( "payload",
                         `Assoc
                           [
                             ("accepts", `Assoc [ ("$var", `String "accepts") ]);
                           ] );
                       ("correlationId", `Assoc [ ("$var", `String "c2") ]);
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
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
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "job:claimed");
                    ("correlationId", `Assoc [ ("$var", `String "c2") ]);
                    ( "payload",
                      `Assoc
                        [ ("response", `Assoc [ ("$var", `String "wordy") ]) ]
                    );
                  ];
              turned_away = None;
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
                       ("channel", `String "job:fail");
                       ( "payload",
                         `Assoc
                           [
                             ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                             ("jobId", `String "job-2");
                             ("jobType", `String "mark");
                             ("attempt", `Int 2);
                             ( "error",
                               `String
                                 "the params of a `mark` job are not \
                                  `MarkJobParams`'s: its `density` is \
                                  malformed" );
                             ("failureClass", `String "deterministic");
                             ("willRetry", `Bool false);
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
                       ("channel", `String "job:claim");
                       ( "payload",
                         `Assoc
                           [
                             ("accepts", `Assoc [ ("$var", `String "accepts") ]);
                           ] );
                       ("correlationId", `Assoc [ ("$var", `String "c3") ]);
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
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
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "job:claim-failed");
                    ("correlationId", `Assoc [ ("$var", `String "c3") ]);
                    ( "payload",
                      `Assoc
                        [
                          ("message", `String "No pending job matches");
                          ("code", `String "none-pending");
                        ] );
                  ];
              turned_away = None;
            };
          Quiet { quiet = 200 };
        ];
    }
