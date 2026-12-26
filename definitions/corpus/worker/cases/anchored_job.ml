open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Worker "anchored-job"
    {
      about =
        "a job anchored to an annotation, a yield job whose context is focused \
         on one, names that annotation as annotationId on each lifecycle \
         message it sends: its job:start, its progress and its settling";
      source = "contract/WORKER-CONTRACT.md § The lifecycle";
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
                  ( "anchor",
                    `Assoc
                      [
                        ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                        ("type", `String "Annotation");
                        ("id", `String "ann-7");
                        ("motivation", `String "linking");
                        ( "target",
                          `Assoc
                            [
                              ("source", `Assoc [ ("$var", `String "r1") ]);
                              ( "selector",
                                `Assoc
                                  [
                                    ("type", `String "TextQuoteSelector");
                                    ( "exact",
                                      `String "the words the reference is on" );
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
                  ( "context",
                    `Assoc
                      [
                        ( "focus",
                          `Assoc
                            [
                              ("kind", `String "annotation");
                              ( "annotation",
                                `Assoc [ ("$var", `String "anchor") ] );
                              ( "sourceResource",
                                `Assoc
                                  [
                                    ("@context", `String "https://schema.org/");
                                    ("@id", `Assoc [ ("$var", `String "r1") ]);
                                    ("name", `String "one");
                                    ("representations", `List []);
                                  ] );
                            ] );
                        ( "graph",
                          `Assoc [ ("nodes", `List []); ("edges", `List []) ] );
                        ("metadata", `Assoc []);
                      ] );
                ];
            };
          Let
            {
              let_ =
                [
                  ( "params",
                    `Assoc
                      [
                        ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                        ("yields", `String "resource");
                        ("title", `String "The reference, written out");
                        ("storageUri", `String "file://generated/anchored.md");
                        ("context", `Assoc [ ("$var", `String "context") ]);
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
                              ("type", `String "yield");
                              ("userId", `Assoc [ ("$var", `String "client") ]);
                              ("created", `String "2026-01-01T00:00:00.000Z");
                              ("revision", `Int 2);
                              ("retryCount", `Int 0);
                              ("maxRetries", `Int 3);
                            ] );
                        ("params", `Assoc [ ("$var", `String "params") ]);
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
                    ("jobType", `String "yield");
                    ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                    ("params", `Assoc [ ("$var", `String "params") ]);
                    ("completedUnits", `List []);
                    ("unitCursors", `Assoc []);
                    ("retryCount", `Int 0);
                    ("maxRetries", `Int 3);
                    ( "description",
                      `Assoc
                        [
                          ("yields", `String "resource");
                          ("title", `String "The reference, written out");
                          ("storageUri", `String "file://generated/anchored.md");
                          ("context", `Assoc [ ("$var", `String "context") ]);
                        ] );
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
                             ("jobType", `String "yield");
                             ("yields", `String "resource");
                             ("annotationId", `String "ann-7");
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
              driver = "progress";
              with_ = Some [ ("percentage", `Int 40) ];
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
                       ("channel", `String "job:report-progress");
                       ( "payload",
                         `Assoc
                           [
                             ("resourceId", `Assoc [ ("$var", `String "r1") ]);
                             ("jobId", `String "job-1");
                             ("jobType", `String "yield");
                             ("annotationId", `String "ann-7");
                             ("attempt", `Int 1);
                             ("percentage", `Int 40);
                             ( "progress",
                               `Assoc
                                 [
                                   ("percentage", `Int 40);
                                   ("annotationId", `String "ann-7");
                                 ] );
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
              driver = "fail";
              with_ =
                Some
                  [
                    ("error", `String "the model timed out");
                    ("failureClass", `String "transient");
                  ];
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
                             ("jobType", `String "yield");
                             ("annotationId", `String "ann-7");
                             ("attempt", `Int 1);
                             ("error", `String "the model timed out");
                             ("failureClass", `String "transient");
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
                    ("channel", `String "job:claim-failed");
                    ("correlationId", `Assoc [ ("$var", `String "c2") ]);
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
