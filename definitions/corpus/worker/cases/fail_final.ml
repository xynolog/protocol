open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Worker "fail-final"
    {
      about =
        "a failure says it will not be retried when it is deterministic or \
         withheld, whatever budget is left, and when the record's budget is \
         spent";
      source = "contract/WORKER-CONTRACT.md § The lifecycle";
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
                      ] );
                ];
            };
          Let
            {
              let_ =
                [
                  ( "job",
                    `Assoc
                      [
                        ("status", `String "running");
                        ( "metadata",
                          `Assoc
                            [
                              ("id", `String "job-1");
                              ("type", `String "mark");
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
                              ("motivation", `String "highlighting");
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
                  ( "spent",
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
                              ("revision", `Int 8);
                              ("retryCount", `Int 3);
                              ("maxRetries", `Int 3);
                            ] );
                        ( "params",
                          `Assoc
                            [
                              ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                              ("motivation", `String "highlighting");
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
                  ( "withheld",
                    `Assoc
                      [
                        ("status", `String "running");
                        ( "metadata",
                          `Assoc
                            [
                              ("id", `String "job-3");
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
                        [ ("response", `Assoc [ ("$var", `String "job") ]) ] );
                  ];
              turned_away = None;
            };
          Claimed
            {
              claimed =
                `Assoc
                  [
                    ("jobId", `String "job-1");
                    ("jobType", `String "mark");
                    ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                    ( "params",
                      `Assoc
                        [
                          ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                          ("motivation", `String "highlighting");
                        ] );
                    ("completedUnits", `List []);
                    ("unitCursors", `Assoc []);
                    ("retryCount", `Int 0);
                    ("maxRetries", `Int 3);
                    ( "description",
                      `Assoc [ ("motivation", `String "highlighting") ] );
                  ];
            };
          Driver
            {
              driver = "fail";
              with_ =
                Some
                  [
                    ("error", `String "the resource has no text");
                    ("failureClass", `String "deterministic");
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
                       ("channel", `String "job:fail");
                       ( "payload",
                         `Assoc
                           [
                             ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                             ("jobId", `String "job-1");
                             ("jobType", `String "mark");
                             ("attempt", `Int 1);
                             ("error", `String "the resource has no text");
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
                        [ ("response", `Assoc [ ("$var", `String "spent") ]) ]
                    );
                  ];
              turned_away = None;
            };
          Claimed
            {
              claimed =
                `Assoc
                  [
                    ("jobId", `String "job-2");
                    ("jobType", `String "mark");
                    ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                    ("params", `Assoc [ ("$var", `String "_") ]);
                    ("completedUnits", `List []);
                    ("unitCursors", `Assoc []);
                    ("retryCount", `Int 3);
                    ("maxRetries", `Int 3);
                    ( "description",
                      `Assoc [ ("motivation", `String "highlighting") ] );
                  ];
            };
          Driver
            {
              driver = "fail";
              with_ = Some [ ("error", `String "the model timed out") ];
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
                       ("channel", `String "job:fail");
                       ( "payload",
                         `Assoc
                           [
                             ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                             ("jobId", `String "job-2");
                             ("jobType", `String "mark");
                             ("attempt", `Int 4);
                             ("error", `String "the model timed out");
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
                    ("channel", `String "job:claimed");
                    ("correlationId", `Assoc [ ("$var", `String "c3") ]);
                    ( "payload",
                      `Assoc
                        [
                          ("response", `Assoc [ ("$var", `String "withheld") ]);
                        ] );
                  ];
              turned_away = None;
            };
          Claimed
            {
              claimed =
                `Assoc
                  [
                    ("jobId", `String "job-3");
                    ("jobType", `String "mark");
                    ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                    ("params", `Assoc [ ("$var", `String "_") ]);
                    ("completedUnits", `List []);
                    ("unitCursors", `Assoc []);
                    ("retryCount", `Int 1);
                    ("maxRetries", `Int 3);
                    ( "description",
                      `Assoc [ ("motivation", `String "highlighting") ] );
                  ];
            };
          Driver
            {
              driver = "fail";
              with_ =
                Some
                  [
                    ( "error",
                      `String "The provider withheld its answer: refusal" );
                    ("failureClass", `String "withheld");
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
                       ("channel", `String "job:fail");
                       ( "payload",
                         `Assoc
                           [
                             ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                             ("jobId", `String "job-3");
                             ("jobType", `String "mark");
                             ("attempt", `Int 2);
                             ( "error",
                               `String
                                 "The provider withheld its answer: refusal" );
                             ("failureClass", `String "withheld");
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
                       ("correlationId", `Assoc [ ("$var", `String "c4") ]);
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
                    ("correlationId", `Assoc [ ("$var", `String "c4") ]);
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
