open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Wire "upload-unanswered"
    {
      about =
        "an upload whose connection closed with no answer is sent once more, \
         whole, with the key it was first sent with, and resolves with the id \
         the gateway answers; nothing is reported";
      source =
        "contract/TRANSPORT-CONTRACT.md § Failures; \
         definitions/tables/retry/rules.ml transport; \
         definitions/tables/client/timing.ml requestRetryPauseMs; \
         definitions/gateway/paths/upload_resource.ml";
      planes = None;
      tier = None;
      telemetry = None;
      steps =
        [
          Driver
            {
              driver = "open";
              with_ =
                Some
                  [
                    ("channels", `List [ `String "beckon:focus" ]);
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
                       ("global", `List [ `String "beckon:focus" ]);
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
          Backend
            {
              backend = Unanswered;
              with_ =
                Some [ ("wire", `String "POST /resources"); ("times", `Int 1) ];
              turned_away = None;
            };
          Driver
            {
              driver = "put";
              with_ =
                Some
                  [
                    ("name", `String "Sent once more");
                    ("format", `String "text/plain");
                    ("storageUri", `String "file://uploads/sent-once-more.txt");
                    ("bytes", `String "c2VudCBvbmNlIG1vcmUsIHJlY29yZGVkIG9uY2U=");
                  ];
              returns = None;
              fails = None;
              as_ = Some "sent";
            };
          Wire
            {
              wire = "POST /resources";
              at = Some Arrival;
              status = None;
              params = None;
              body = None;
              token = None;
              headers =
                Some
                  [ ("Idempotency-Key", `Assoc [ ("$fresh", `String "key") ]) ];
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Wire
            {
              wire = "POST /resources";
              at = None;
              status = Some 202;
              params = None;
              body = None;
              token = None;
              headers =
                Some [ ("Idempotency-Key", `Assoc [ ("$var", `String "key") ]) ];
              answer =
                Some
                  (`Assoc
                     [ ("resourceId", `Assoc [ ("$var", `String "uploaded") ]) ]);
              as_ = None;
              follows = None;
              waited = None;
            };
          Settles
            {
              settles = "sent";
              returns =
                Some
                  (`Assoc
                     [ ("resourceId", `Assoc [ ("$var", `String "uploaded") ]) ]);
              fails = None;
              abandoned = None;
            };
          Backend
            {
              backend = Uploaded;
              with_ =
                Some
                  [
                    ("resource", `Assoc [ ("$var", `String "uploaded") ]);
                    ("bytes", `String "c2VudCBvbmNlIG1vcmUsIHJlY29yZGVkIG9uY2U=");
                    ( "fields",
                      `Assoc
                        [
                          ("name", `String "Sent once more");
                          ("format", `String "text/plain");
                          ( "storageUri",
                            `String "file://uploads/sent-once-more.txt" );
                        ] );
                  ];
              turned_away = None;
            };
          Quiet { quiet = 300 };
        ];
    }
