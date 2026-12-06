open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/sdk/live" "job-created"
    {
      about =
        "a follower names its job before anything else of it: the queue's \
         answer to job:create is its first event, ahead of a frame of the job \
         that reached the client before the reply did";
      source = "contract/JOBS.md § Following a job";
      planes = None;
      tier = Some Parity;
      telemetry = None;
      steps =
        [
          Backend
            {
              backend = Listen;
              with_ = Some [ ("channels", `List [ `String "job:create" ]) ];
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
                          ("jobSilenceMs", `Int 60000);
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
