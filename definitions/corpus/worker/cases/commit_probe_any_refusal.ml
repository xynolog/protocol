open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Worker "commit-probe-any-refusal"
    {
      about =
        "a question the record refuses under another code than `not-found`, or \
         under none, was answered all the same: neither commit is established, \
         and each job's failure says the record's refusal was what was \
         observed";
      source = "contract/WORKER-CONTRACT.md § Committing annotations";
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
          Let
            {
              let_ =
                [
                  ( "job2",
                    `Assoc
                      [
                        ("status", `String "running");
                        ( "metadata",
                          `Assoc
                            [
                              ("id", `String "job-2");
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
          Let
            {
              let_ =
                [
                  ( "first",
                    `Assoc
                      [
                        ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                        ("type", `String "Annotation");
                        ("id", `String "ann-1");
                        ("motivation", `String "highlighting");
                        ( "target",
                          `Assoc
                            [
                              ("source", `Assoc [ ("$var", `String "r1") ]);
                              ( "selector",
                                `Assoc
                                  [
                                    ("type", `String "TextQuoteSelector");
                                    ( "exact",
                                      `String "the words of annotation 1" );
                                  ] );
                            ] );
                        ("created", `String "2026-01-01T00:00:00.000Z");
                      ] );
                ];
            };
          Let
            {
              let_ =
                [
                  ( "last",
                    `Assoc
                      [
                        ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                        ("type", `String "Annotation");
                        ("id", `String "ann-2");
                        ("motivation", `String "highlighting");
                        ( "target",
                          `Assoc
                            [
                              ("source", `Assoc [ ("$var", `String "r1") ]);
                              ( "selector",
                                `Assoc
                                  [
                                    ("type", `String "TextQuoteSelector");
                                    ( "exact",
                                      `String "the words of annotation 2" );
                                  ] );
                            ] );
                        ("created", `String "2026-01-01T00:00:00.000Z");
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
                          `String "job:claim";
                          `String "mark:commit";
                          `String "browse:annotation-requested";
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
                    ("commits", `Bool true);
                    ( "timing",
                      `Assoc
                        [
                          ("reconnectMs", `Int 50);
                          ("lazyRemoveMs", `Int 50);
                          ("markCommitTimeoutMs", `Int 300);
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
                             `String "browse:annotation-failed";
                             `String "browse:annotation-result";
                             `String "job:cancel-requested";
                             `String "job:claim-failed";
                             `String "job:claimed";
                             `String "job:queued";
                             `String "mark:commit-failed";
                             `String "mark:commit-ok";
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
                        ] );
                    ("completedUnits", `List []);
                    ("unitCursors", `Assoc []);
                    ("retryCount", `Int 0);
                    ("maxRetries", `Int 3);
                    ( "description",
                      `Assoc [ ("motivation", `String "highlighting") ] );
                  ];
            };
          Driver
            {
              driver = "start";
              with_ = None;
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
                       ("channel", `String "job:start");
                       ( "payload",
                         `Assoc
                           [
                             ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                             ("jobId", `String "job-1");
                             ("jobType", `String "mark");
                             ("attempt", `Int 1);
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
          Driver
            {
              driver = "commit";
              with_ =
                Some
                  [
                    ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                    ( "annotations",
                      `List
                        [
                          `Assoc [ ("$var", `String "first") ];
                          `Assoc [ ("$var", `String "last") ];
                        ] );
                  ];
              returns = None;
              fails = None;
              as_ = Some "commit";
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
                       ("channel", `String "mark:commit");
                       ( "payload",
                         `Assoc
                           [
                             ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                             ( "annotations",
                               `List
                                 [
                                   `Assoc [ ("$var", `String "first") ];
                                   `Assoc [ ("$var", `String "last") ];
                                 ] );
                             ("jobId", `String "job-1");
                           ] );
                       ("correlationId", `Assoc [ ("$var", `String "m1") ]);
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                     ]);
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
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
                       ("channel", `String "browse:annotation-requested");
                       ( "payload",
                         `Assoc
                           [
                             ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                             ("annotationId", `String "ann-2");
                           ] );
                       ("correlationId", `Assoc [ ("$var", `String "p1") ]);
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
                    ("channel", `String "browse:annotation-failed");
                    ("correlationId", `Assoc [ ("$var", `String "p1") ]);
                    ( "payload",
                      `Assoc
                        [
                          ("message", `String "Not a caller this answers");
                          ("code", `String "unauthorized");
                        ] );
                  ];
              turned_away = None;
            };
          Settles
            {
              settles = "commit";
              returns = None;
              fails = Some (`Assoc [ ("code", `String "bus.timeout") ]);
              abandoned = None;
            };
          Driver
            {
              driver = "fail";
              with_ =
                Some [ ("error", `String "the commit was not established") ];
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
                       ("channel", `String "job:fail");
                       ( "payload",
                         `Assoc
                           [
                             ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                             ("jobId", `String "job-1");
                             ("jobType", `String "mark");
                             ("attempt", `Int 1);
                             ("error", `String "the commit was not established");
                             ("durability", `String "probe-refused");
                             ("willRetry", `Bool true);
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
                        [ ("response", `Assoc [ ("$var", `String "job2") ]) ] );
                  ];
              turned_away = None;
            };
          Claimed
            {
              claimed =
                `Assoc
                  [
                    ("jobId", `String "job-2");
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
          Driver
            {
              driver = "start";
              with_ = None;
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
                       ("channel", `String "job:start");
                       ( "payload",
                         `Assoc
                           [
                             ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                             ("jobId", `String "job-2");
                             ("jobType", `String "mark");
                             ("attempt", `Int 1);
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
          Driver
            {
              driver = "commit";
              with_ =
                Some
                  [
                    ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                    ( "annotations",
                      `List
                        [
                          `Assoc [ ("$var", `String "first") ];
                          `Assoc [ ("$var", `String "last") ];
                        ] );
                  ];
              returns = None;
              fails = None;
              as_ = Some "commit2";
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
                       ("channel", `String "mark:commit");
                       ( "payload",
                         `Assoc
                           [
                             ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                             ( "annotations",
                               `List
                                 [
                                   `Assoc [ ("$var", `String "first") ];
                                   `Assoc [ ("$var", `String "last") ];
                                 ] );
                             ("jobId", `String "job-2");
                           ] );
                       ("correlationId", `Assoc [ ("$var", `String "m2") ]);
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                     ]);
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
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
                       ("channel", `String "browse:annotation-requested");
                       ( "payload",
                         `Assoc
                           [
                             ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                             ("annotationId", `String "ann-2");
                           ] );
                       ("correlationId", `Assoc [ ("$var", `String "p2") ]);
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
                    ("channel", `String "browse:annotation-failed");
                    ("correlationId", `Assoc [ ("$var", `String "p2") ]);
                    ( "payload",
                      `Assoc [ ("message", `String "The view cannot be read") ]
                    );
                  ];
              turned_away = None;
            };
          Settles
            {
              settles = "commit2";
              returns = None;
              fails = Some (`Assoc [ ("code", `String "bus.timeout") ]);
              abandoned = None;
            };
          Driver
            {
              driver = "fail";
              with_ =
                Some [ ("error", `String "the commit was not established") ];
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
                       ("channel", `String "job:fail");
                       ( "payload",
                         `Assoc
                           [
                             ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                             ("jobId", `String "job-2");
                             ("jobType", `String "mark");
                             ("attempt", `Int 1);
                             ("error", `String "the commit was not established");
                             ("durability", `String "probe-refused");
                             ("willRetry", `Bool true);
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
                       ("correlationId", `Assoc [ ("$var", `String "c3") ]);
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
                    ("correlationId", `Assoc [ ("$var", `String "c3") ]);
                    ( "payload",
                      `Assoc
                        [
                          ("message", `String "No pending job matches");
                          ("code", `String "none-pending");
                        ] );
                  ];
              turned_away = None;
            };
          Quiet { quiet = 200 };
        ];
    }
