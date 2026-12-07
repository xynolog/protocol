open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Live "job-failed"
    {
      about =
        "a job's failure reaches the client that follows it as a frame: one \
         the queue will try again is a setback the follower reports and \
         follows past, and it does not ask for the status of the attempt that \
         died however long the next takes to begin; one that is final ends the \
         follower as failed, under the code every SDK reports it by and with \
         the class its worker gave it";
      source =
        "contract/JOBS.md § Following a job; \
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
                    ("channel", `String "job:fail");
                    ( "payload",
                      `Assoc
                        [
                          ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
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
                                ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                                ("jobId", `String "job-1");
                                ("jobType", `String "mark");
                                ("attempt", `Int 1);
                                ("error", `String "the model did not answer");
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
                    ("channel", `String "job:fail");
                    ( "payload",
                      `Assoc
                        [
                          ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                          ("jobId", `String "job-1");
                          ("jobType", `String "mark");
                          ("attempt", `Int 2);
                          ("error", `String "the model did not answer");
                          ("failureClass", `String "deterministic");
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
                          ("failureClass", `String "deterministic");
                        ] );
                  ];
            };
          Quiet { quiet = 300 };
        ];
    }
