open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Live "job-announced"
    {
      about =
        "the queue announces each change of a job: its completion ends the \
         job's follower as its worker's own word of it would, though that \
         never came, and the follower asks for nothing; another job's ends \
         nothing";
      source = "contract/JOBS.md § Following a job, § job:announce";
      planes = None;
      tier = Some Parity;
      telemetry = None;
      steps =
        [
          Backend
            {
              backend = Listen;
              with_ =
                Some
                  [
                    ( "channels",
                      `List
                        [ `String "job:create"; `String "job:status-requested" ]
                    );
                  ];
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
                          ("busRequestTimeoutMs", `Int 5000);
                          ("invalidationWindowMs", `Int 100);
                          ("reconnectMs", `Int 50);
                          ("lazyRemoveMs", `Int 50);
                          ("lingerMs", `Int 50);
                        ] );
                  ];
              returns = None;
              fails = None;
              as_ = None;
            };
          State { state = Open };
          Driver
            {
              driver = "markDelegate";
              with_ =
                Some
                  [
                    ("observer", `String "job");
                    ("resource", `Assoc [ ("$var", `String "r1") ]);
                    ("params", `Assoc [ ("motivation", `String "highlighting") ]);
                  ];
              returns = None;
              fails = None;
              as_ = None;
            };
          Bus_fetch
            {
              fetch = "job:create";
              payload =
                Some
                  (`Assoc
                     [
                       ("jobType", `String "mark");
                       ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                       ( "params",
                         `Assoc [ ("motivation", `String "highlighting") ] );
                     ]);
              as_ = "c1";
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "job:created");
                    ("correlationId", `Assoc [ ("$var", `String "c1") ]);
                    ( "payload",
                      `Assoc
                        [ ("response", `Assoc [ ("jobId", `String "job-1") ]) ]
                    );
                  ];
              turned_away = None;
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "job:announce");
                    ( "payload",
                      `Assoc
                        [
                          ("jobId", `String "job-1");
                          ( "job",
                            `Assoc
                              [
                                ("status", `String "running");
                                ( "metadata",
                                  `Assoc
                                    [
                                      ("id", `String "job-1");
                                      ("type", `String "mark");
                                      ( "userId",
                                        `Assoc [ ("$var", `String "client") ] );
                                      ( "created",
                                        `String "2026-01-01T00:00:00.000Z" );
                                      ("revision", `Int 2);
                                      ("retryCount", `Int 0);
                                      ("maxRetries", `Int 1);
                                    ] );
                                ( "params",
                                  `Assoc
                                    [
                                      ( "resourceId",
                                        `Assoc [ ("$var", `String "r1") ] );
                                      ("motivation", `String "highlighting");
                                    ] );
                                ("startedAt", `String "2026-01-01T00:00:01.000Z");
                                ("progress", `Assoc []);
                              ] );
                        ] );
                  ];
              turned_away = None;
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "job:announce");
                    ( "payload",
                      `Assoc
                        [
                          ("jobId", `String "job-2");
                          ( "job",
                            `Assoc
                              [
                                ("status", `String "complete");
                                ( "metadata",
                                  `Assoc
                                    [
                                      ("id", `String "job-2");
                                      ("type", `String "mark");
                                      ( "userId",
                                        `Assoc [ ("$var", `String "client") ] );
                                      ( "created",
                                        `String "2026-01-01T00:00:00.000Z" );
                                      ("revision", `Int 3);
                                      ("retryCount", `Int 0);
                                      ("maxRetries", `Int 1);
                                    ] );
                                ( "params",
                                  `Assoc
                                    [
                                      ( "resourceId",
                                        `Assoc [ ("$var", `String "r1") ] );
                                      ("motivation", `String "highlighting");
                                    ] );
                                ("startedAt", `String "2026-01-01T00:00:01.000Z");
                                ( "completedAt",
                                  `String "2026-01-01T00:00:05.000Z" );
                                ( "result",
                                  `Assoc
                                    [ ("found", `Int 2); ("persisted", `Int 2) ]
                                );
                              ] );
                        ] );
                  ];
              turned_away = None;
            };
          Quiet { quiet = 300 };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "job:announce");
                    ( "payload",
                      `Assoc
                        [
                          ("jobId", `String "job-1");
                          ( "job",
                            `Assoc
                              [
                                ("status", `String "complete");
                                ( "metadata",
                                  `Assoc
                                    [
                                      ("id", `String "job-1");
                                      ("type", `String "mark");
                                      ( "userId",
                                        `Assoc [ ("$var", `String "client") ] );
                                      ( "created",
                                        `String "2026-01-01T00:00:00.000Z" );
                                      ("revision", `Int 3);
                                      ("retryCount", `Int 0);
                                      ("maxRetries", `Int 1);
                                    ] );
                                ( "params",
                                  `Assoc
                                    [
                                      ( "resourceId",
                                        `Assoc [ ("$var", `String "r1") ] );
                                      ("motivation", `String "highlighting");
                                    ] );
                                ("startedAt", `String "2026-01-01T00:00:01.000Z");
                                ( "completedAt",
                                  `String "2026-01-01T00:00:05.000Z" );
                                ( "result",
                                  `Assoc
                                    [ ("found", `Int 2); ("persisted", `Int 2) ]
                                );
                              ] );
                        ] );
                  ];
              turned_away = None;
            };
          Reaches
            {
              reaches = "job";
              state =
                `Assoc
                  [
                    ("status", `String "ready");
                    ( "value",
                      `Assoc
                        [
                          ("kind", `String "complete");
                          ( "data",
                            `Assoc
                              [
                                ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                                ("jobId", `String "job-1");
                                ("jobType", `String "mark");
                                ( "result",
                                  `Assoc
                                    [ ("found", `Int 2); ("persisted", `Int 2) ]
                                );
                              ] );
                        ] );
                  ];
            };
          Completes { completes = "job" };
          Quiet { quiet = 300 };
        ];
    }
