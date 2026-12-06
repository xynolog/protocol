open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/worker/cases" "claim-on-announcement"
    {
      about =
        "an announcement that matches what a worker accepts makes an idle \
         worker claim, and one that matches none of it does not";
      source = "contract/WORKER-CONTRACT.md § Claiming";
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
                    ("channel", `String "job:claim-failed");
                    ("correlationId", `Assoc [ ("$var", `String "c1") ]);
                    ( "payload",
                      `Assoc
                        [
                          ("message", `String "No pending job matches");
                          ("code", `String "none-pending");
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
                    ("channel", `String "job:queued");
                    ( "payload",
                      `Assoc
                        [
                          ("jobId", `String "job-8");
                          ("jobType", `String "mark");
                          ("resourceId", `Assoc [ ("$var", `String "r2") ]);
                          ("userId", `Assoc [ ("$var", `String "client") ]);
                          ( "params",
                            `Assoc
                              [
                                ("motivation", `String "tagging");
                                ("schemaId", `String "irac");
                                ("categories", `List [ `String "Issue" ]);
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
                    ("channel", `String "job:queued");
                    ( "payload",
                      `Assoc
                        [
                          ("jobId", `String "job-9");
                          ("jobType", `String "mark");
                          ("resourceId", `Assoc [ ("$var", `String "r2") ]);
                          ("userId", `Assoc [ ("$var", `String "client") ]);
                          ( "params",
                            `Assoc [ ("motivation", `String "highlighting") ] );
                        ] );
                  ];
              turned_away = None;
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
