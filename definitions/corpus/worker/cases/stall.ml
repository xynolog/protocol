open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Worker "stall"
    {
      about =
        "a held job that shows no activity for the stall threshold is reported \
         as stalled, and one that keeps reporting is not; an idle worker is \
         never stalled";
      source = "contract/WORKER-CONTRACT.md § Liveness";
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
                        [
                          ("reconnectMs", `Int 50);
                          ("lazyRemoveMs", `Int 50);
                          ("heldJobStallMs", `Int 600);
                          ("heldJobStallCheckMs", `Int 50);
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
                    ("channel", `String "job:claim-failed");
                    ("correlationId", `Assoc [ ("$var", `String "c1") ]);
                    ( "payload",
                      `Assoc
                        [
                          ("message", `String "No pending job matches");
                          ("code", `String "none-pending");
                        ] );
                  ];
              turned_away = None;
            };
          Quiet { quiet = 900 };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "job:queued");
                    ( "payload",
                      `Assoc
                        [
                          ("jobId", `String "job-9");
                          ("jobType", `String "mark");
                          ("resourceId", `Assoc [ ("$var", `String "r2") ]);
                          ("userId", `Assoc [ ("$var", `String "client") ]);
                          ( "params",
                            `Assoc [ ("motivation", `String "highlighting") ] );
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
          Quiet { quiet = 350 };
          Driver
            {
              driver = "progress";
              with_ = Some [ ("percentage", `Int 10) ];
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
                       ("channel", `String "job:report-progress");
                       ( "payload",
                         `Assoc
                           [
                             ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                             ("jobId", `String "job-1");
                             ("jobType", `String "mark");
                             ("attempt", `Int 1);
                             ("percentage", `Int 10);
                             ("progress", `Assoc [ ("percentage", `Int 10) ]);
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
          Quiet { quiet = 350 };
          Stalled { stalled = `String "job-1" };
        ];
    }
