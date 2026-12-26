open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Live "job-failed-unheard"
    {
      about =
        "a job that fails while nothing reaches the client that follows it: \
         the follower asks for the job's status once its stream is open again, \
         and a status of failed ends it as the frame would have, under the \
         code every SDK reports it by and with the class the status states";
      source =
        "contract/JOBS.md § Following a job; \
         definitions/tables/errors/codes.ml job";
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
                          ("kind", `String "created");
                          ("data", `Assoc [ ("jobId", `String "job-1") ]);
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
                    ("channel", `String "job:fail");
                    ( "payload",
                      `Assoc
                        [
                          ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                          ("attempt", `Int 1);
                          ("error", `String "the worker gave up");
                          ("failureClass", `String "withheld");
                          ("willRetry", `Bool false);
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
                                ("status", `String "failed");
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
                                ("error", `String "the worker gave up");
                                ("failureClass", `String "withheld");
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
                    ("status", `String "failed");
                    ( "error",
                      `Assoc
                        [
                          ("code", `String "job.failed");
                          ("failureClass", `String "withheld");
                        ] );
                  ];
            };
          Quiet { quiet = 300 };
        ];
    }
