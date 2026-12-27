open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let the_job =
  snd
    (Definitions_examples.A_job.pending 1 ~verb:Yield
       ~resource:(`String "res-one") ~revision:1)

let v =
  Author.case Places.Wire "job-create"
    {
      about =
        "asking for a job resolves with the job as the dispatcher made it, and \
         one the dispatcher refuses fails with that refusal rather than \
         passing in silence";
      source =
        "contract/TRANSPORT-CONTRACT.md § Requests; contract/JOBS.md § \
         job:create; definitions/tables/bus/registry.ml operations";
      planes = None;
      tier = None;
      telemetry = None;
      steps =
        [
          Let
            {
              let_ =
                [
                  ( "asked",
                    `Assoc
                      [
                        ("key", `String "asked-1");
                        ( "job",
                          `Assoc
                            [
                              ("jobType", `String "yield");
                              ( "params",
                                `Assoc
                                  [
                                    ("yields", `String "resource");
                                    ("title", `String "A generated page");
                                    ( "storageUri",
                                      `String "file://generated/a-page.md" );
                                    ("entityTypes", `List [ `String "Unicorn" ]);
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
                                                        `String
                                                          "https://schema.org/"
                                                      );
                                                      ("@id", `String "res-one");
                                                      ("name", `String "one");
                                                      ( "representations",
                                                        `List [] );
                                                    ] );
                                              ] );
                                          ( "graph",
                                            `Assoc
                                              [
                                                ("nodes", `List []);
                                                ("edges", `List []);
                                              ] );
                                          ("metadata", `Assoc []);
                                        ] );
                                  ] );
                            ] );
                      ] );
                ];
            };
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
                    ( "channels",
                      `List
                        [ `String "job:create-failed"; `String "job:created" ]
                    );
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
                             `String "job:create-failed"; `String "job:created";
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
              driver = "request";
              with_ =
                Some
                  [
                    ("operation", `String "job:create");
                    ("payload", `Assoc [ ("$var", `String "asked") ]);
                    ("timeoutMs", `Int 10000);
                  ];
              returns = None;
              fails = None;
              as_ = Some "job1";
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
                       ("channel", `String "job:create");
                       ("payload", `Assoc [ ("$var", `String "asked") ]);
                       ("correlationId", `Assoc [ ("$var", `String "jobCid1") ]);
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
                    ("channel", `String "job:created");
                    ("correlationId", `Assoc [ ("$var", `String "jobCid1") ]);
                    ("payload", `Assoc [ ("response", the_job) ]);
                  ];
              turned_away = None;
            };
          Settles
            {
              settles = "job1";
              returns = Some (`Assoc [ ("response", the_job) ]);
              fails = None;
              abandoned = None;
            };
          Driver
            {
              driver = "request";
              with_ =
                Some
                  [
                    ("operation", `String "job:create");
                    ("payload", `Assoc [ ("$var", `String "asked") ]);
                    ("timeoutMs", `Int 10000);
                  ];
              returns = None;
              fails = None;
              as_ = Some "job2";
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
                       ("channel", `String "job:create");
                       ("payload", `Assoc [ ("$var", `String "asked") ]);
                       ("correlationId", `Assoc [ ("$var", `String "jobCid2") ]);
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
                    ("channel", `String "job:create-failed");
                    ("correlationId", `Assoc [ ("$var", `String "jobCid2") ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "message",
                            `String "Entity type not registered: Unicorn" );
                        ] );
                  ];
              turned_away = None;
            };
          Settles
            {
              settles = "job2";
              returns = None;
              fails = Some (`Assoc [ ("code", `String "bus.rejected") ]);
              abandoned = None;
            };
          Driver
            {
              driver = "request";
              with_ =
                Some
                  [
                    ("operation", `String "job:create");
                    ("payload", `Assoc [ ("$var", `String "asked") ]);
                    ("timeoutMs", `Int 10000);
                  ];
              returns = None;
              fails = None;
              as_ = Some "job3";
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
                       ("channel", `String "job:create");
                       ("payload", `Assoc [ ("$var", `String "asked") ]);
                       ("correlationId", `Assoc [ ("$var", `String "jobCid3") ]);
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
                    ("channel", `String "job:create-failed");
                    ("correlationId", `Assoc [ ("$var", `String "jobCid3") ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "message",
                            `String
                              "No subscriber for frame:entity-types-requested: \
                               the service that answers it is not connected" );
                          ("code", `String "peer-unavailable");
                        ] );
                  ];
              turned_away = None;
            };
          Settles
            {
              settles = "job3";
              returns = None;
              fails = Some (`Assoc [ ("code", `String "bus.peer-unavailable") ]);
              abandoned = None;
            };
        ];
    }
