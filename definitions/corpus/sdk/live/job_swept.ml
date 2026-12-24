open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Live "job-swept"
    {
      about =
        "a job whose worker went silent, concluded by the dispatcher's sweep: \
         its job:conclude is read as the job:fail it stands for, so one the \
         queue will try again is a setback the follower reports and follows \
         past, without asking for the status of the attempt that died, and one \
         that is final ends the follower as failed, under the code every SDK \
         reports it by and with the class the sweep gave it";
      source =
        "contract/JOBS.md § Following a job, § job:conclude; \
         definitions/tables/client/timing.ml jobSilenceMs; \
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
                          ("jobSilenceMs", `Int 1000);
                          ("jobStatusPollMs", `Int 60000);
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
                    ("channel", `String "job:conclude");
                    ( "payload",
                      `Assoc
                        [
                          ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                          ("outcome", `String "failed");
                          ("requester", `Assoc [ ("$var", `String "client") ]);
                          ("attempt", `Int 1);
                          ("error", `String "worker presumed dead");
                          ("failureClass", `String "transient");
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
                                ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                                ("jobId", `String "job-1");
                                ("jobType", `String "mark");
                                ("attempt", `Int 1);
                                ("error", `String "worker presumed dead");
                                ("failureClass", `String "transient");
                                ("willRetry", `Bool true);
                              ] );
                        ] );
                  ];
            };
          Quiet { quiet = 2000 };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "job:conclude");
                    ( "payload",
                      `Assoc
                        [
                          ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                          ("outcome", `String "failed");
                          ("requester", `Assoc [ ("$var", `String "client") ]);
                          ("attempt", `Int 2);
                          ("error", `String "worker presumed dead");
                          ("failureClass", `String "transient");
                          ("willRetry", `Bool false);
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
                          ("failureClass", `String "transient");
                        ] );
                  ];
            };
          Quiet { quiet = 300 };
        ];
    }
