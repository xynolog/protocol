open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/sdk/wire" "job-cancel-outcomes"
    {
      about =
        "a cancellation the dispatcher did not act on resolves with \
         `cancelled: false`, as one it acted on resolves with true; one the \
         dispatcher's store failed, answered with its message and no code, is \
         rejected";
      source =
        "contract/JOBS.md § job:cancel-requested; specs/src/errors/codes.json \
         busRequest";
      planes = None;
      tier = None;
      telemetry = None;
      steps =
        [
          Backend
            {
              backend = Listen;
              with_ =
                Some [ ("channels", `List [ `String "job:cancel-requested" ]) ];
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
                        [ `String "job:cancel-failed"; `String "job:cancel-ok" ]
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
                             `String "job:cancel-failed";
                             `String "job:cancel-ok";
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
                    ("operation", `String "job:cancel-requested");
                    ("payload", `Assoc [ ("jobId", `String "job-1") ]);
                    ("timeoutMs", `Int 10000);
                  ];
              returns = None;
              fails = None;
              as_ = Some "declined";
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
                       ("channel", `String "job:cancel-requested");
                       ("payload", `Assoc [ ("jobId", `String "job-1") ]);
                       ("correlationId", `Assoc [ ("$var", `String "cid1") ]);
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
                    ("channel", `String "job:cancel-ok");
                    ("correlationId", `Assoc [ ("$var", `String "cid1") ]);
                    ( "payload",
                      `Assoc
                        [ ("response", `Assoc [ ("cancelled", `Bool false) ]) ]
                    );
                  ];
              turned_away = None;
            };
          Settles
            {
              settles = "declined";
              returns =
                Some
                  (`Assoc
                     [ ("response", `Assoc [ ("cancelled", `Bool false) ]) ]);
              fails = None;
              abandoned = None;
            };
          Driver
            {
              driver = "request";
              with_ =
                Some
                  [
                    ("operation", `String "job:cancel-requested");
                    ("payload", `Assoc [ ("jobId", `String "job-2") ]);
                    ("timeoutMs", `Int 10000);
                  ];
              returns = None;
              fails = None;
              as_ = Some "failed";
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
                       ("channel", `String "job:cancel-requested");
                       ("payload", `Assoc [ ("jobId", `String "job-2") ]);
                       ("correlationId", `Assoc [ ("$var", `String "cid2") ]);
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
                    ("channel", `String "job:cancel-failed");
                    ("correlationId", `Assoc [ ("$var", `String "cid2") ]);
                    ( "payload",
                      `Assoc
                        [ ("message", `String "the job store is unavailable") ]
                    );
                  ];
              turned_away = None;
            };
          Settles
            {
              settles = "failed";
              returns = None;
              fails = Some (`Assoc [ ("code", `String "bus.rejected") ]);
              abandoned = None;
            };
        ];
    }
