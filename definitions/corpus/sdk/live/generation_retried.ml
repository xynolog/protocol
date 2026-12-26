open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Live "generation-retried"
    {
      about =
        "a generation's setback is not its end: a job:fail the queue will try \
         again is reported and followed past, as a mark job's is, asking for \
         nothing, and the frames of the attempt that follows are the job's to \
         their completion";
      source = "contract/JOBS.md § Following a job";
      planes = None;
      tier = Some Parity;
      telemetry = None;
      steps =
        [
          Let
            {
              let_ =
                [
                  ( "params",
                    `Assoc
                      [
                        ("yields", `String "resource");
                        ("title", `String "A summary");
                        ("storageUri", `String "file://a-summary.md");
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
                                            `String "https://schema.org/" );
                                          ("@id", `String "res-one");
                                          ("name", `String "one");
                                          ("representations", `List []);
                                        ] );
                                  ] );
                              ( "graph",
                                `Assoc
                                  [ ("nodes", `List []); ("edges", `List []) ]
                              );
                              ("metadata", `Assoc []);
                            ] );
                      ] );
                ];
            };
          Backend
            {
              backend = Listen;
              with_ =
                Some
                  [
                    ( "channels",
                      `List
                        [
                          `String "job:create";
                          `String "job:status-requested";
                          `String "job:cancel-requested";
                        ] );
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
              driver = "yieldDelegate";
              with_ =
                Some
                  [
                    ("observer", `String "job");
                    ("params", `Assoc [ ("$var", `String "params") ]);
                    ("stallDeadlineMs", `Int 60000);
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
                       ("jobType", `String "yield");
                       ("params", `Assoc [ ("$var", `String "params") ]);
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
                                      ("type", `String "yield");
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
                                      ("resourceId", `String "res-one");
                                      ("title", `String "A summary");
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
                    ("channel", `String "job:fail");
                    ( "payload",
                      `Assoc
                        [
                          ("resourceId", `String "res-one");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ("attempt", `Int 1);
                          ("error", `String "the model did not answer");
                          ("willRetry", `Bool true);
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
                          ("kind", `String "failed");
                          ( "data",
                            `Assoc
                              [
                                ("_userId", `Assoc [ ("$var", `String "_") ]);
                                ("resourceId", `String "res-one");
                                ("jobId", `String "job-1");
                                ("jobType", `String "yield");
                                ("attempt", `Int 1);
                                ("error", `String "the model did not answer");
                                ("willRetry", `Bool true);
                              ] );
                        ] );
                  ];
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
                                ("status", `String "pending");
                                ( "metadata",
                                  `Assoc
                                    [
                                      ("id", `String "job-1");
                                      ("type", `String "yield");
                                      ( "userId",
                                        `Assoc [ ("$var", `String "client") ] );
                                      ( "created",
                                        `String "2026-01-01T00:00:00.000Z" );
                                      ("revision", `Int 3);
                                      ("retryCount", `Int 1);
                                      ("maxRetries", `Int 1);
                                    ] );
                                ( "params",
                                  `Assoc
                                    [
                                      ("resourceId", `String "res-one");
                                      ("title", `String "A summary");
                                    ] );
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
                          ("jobId", `String "job-1");
                          ( "job",
                            `Assoc
                              [
                                ("status", `String "running");
                                ( "metadata",
                                  `Assoc
                                    [
                                      ("id", `String "job-1");
                                      ("type", `String "yield");
                                      ( "userId",
                                        `Assoc [ ("$var", `String "client") ] );
                                      ( "created",
                                        `String "2026-01-01T00:00:00.000Z" );
                                      ("revision", `Int 4);
                                      ("retryCount", `Int 1);
                                      ("maxRetries", `Int 1);
                                    ] );
                                ( "params",
                                  `Assoc
                                    [
                                      ("resourceId", `String "res-one");
                                      ("title", `String "A summary");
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
                    ("channel", `String "job:report-progress");
                    ( "payload",
                      `Assoc
                        [
                          ("resourceId", `String "res-one");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ("percentage", `Int 40);
                          ("progress", `Assoc [ ("percentage", `Int 40) ]);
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
                          ("kind", `String "progress");
                          ("data", `Assoc [ ("percentage", `Int 40) ]);
                        ] );
                  ];
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "job:complete");
                    ( "payload",
                      `Assoc
                        [
                          ("resourceId", `String "res-one");
                          ("jobId", `String "job-1");
                          ("jobType", `String "yield");
                          ("attempt", `Int 2);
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
                                ("_userId", `Assoc [ ("$var", `String "_") ]);
                                ("resourceId", `String "res-one");
                                ("jobId", `String "job-1");
                                ("jobType", `String "yield");
                                ("attempt", `Int 2);
                              ] );
                        ] );
                  ];
            };
          Completes { completes = "job" };
          Quiet { quiet = 300 };
        ];
    }
