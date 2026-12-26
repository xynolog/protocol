open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Live "job-across-drop"
    {
      about =
        "a job's end reaches the client that follows it as passing frames, its \
         worker's and the dispatcher's announcement, which a dropped stream \
         loses: the follower asks for the job's status once its stream is open \
         again, and reports the end it was not sent";
      source =
        "contract/JOBS.md § Following a job; contract/TRANSPORT-CONTRACT.md § \
         What repairs a passing frame";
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
                    ("channel", `String "job:report-progress");
                    ( "payload",
                      `Assoc
                        [
                          ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                          ("percentage", `Int 10);
                          ("progress", `Assoc [ ("percentage", `Int 10) ]);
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
                          ("data", `Assoc [ ("percentage", `Int 10) ]);
                        ] );
                  ];
            };
          Backend { backend = Down; with_ = None; turned_away = None };
          State { state = Reconnecting };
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
                          ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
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
                                ("result", `Assoc []);
                              ] );
                        ] );
                  ];
              turned_away = None;
            };
          Backend { backend = Up; with_ = None; turned_away = None };
          State { state = Open };
          Bus_fetch
            {
              fetch = "job:status-requested";
              payload = Some (`Assoc [ ("jobId", `String "job-1") ]);
              as_ = "s1";
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "job:status-result");
                    ("correlationId", `Assoc [ ("$var", `String "s1") ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "response",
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
                                ("result", `Assoc []);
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
                              ] );
                        ] );
                  ];
            };
          Completes { completes = "job" };
          Quiet { quiet = 300 };
        ];
    }
