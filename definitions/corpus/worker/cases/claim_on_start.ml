open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Worker "claim-on-start"
    {
      about =
        "a worker's stream names its claim's replies and the two broadcasts it \
         reads; once the stream is open it claims, with what it accepts, and \
         holds the job it is handed as the record states it";
      source =
        "contract/WORKER-CONTRACT.md § The stream, § Claiming, § The claimed \
         record";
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
                              ("revision", `Int 4);
                              ("retryCount", `Int 1);
                              ("maxRetries", `Int 3);
                            ] );
                        ( "params",
                          `Assoc
                            [
                              ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                              ("motivation", `String "highlighting");
                              ("density", `Int 3);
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
                          ("density", `Int 3);
                        ] );
                    ("completedUnits", `List []);
                    ("unitCursors", `Assoc []);
                    ("retryCount", `Int 1);
                    ("maxRetries", `Int 3);
                    ( "description",
                      `Assoc
                        [
                          ("motivation", `String "highlighting");
                          ("density", `Int 3);
                        ] );
                  ];
            };
          Quiet { quiet = 200 };
        ];
    }
