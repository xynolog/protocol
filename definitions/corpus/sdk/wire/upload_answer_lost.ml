open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Wire "upload-answer-lost"
    {
      about =
        "an upload the gateway answered, whose answer never reached the \
         client, is sent once more with the key it was first sent with; the \
         repeat is answered with the resource the first made, and the upload \
         resolves with its id; nothing is reported";
      source =
        "contract/TRANSPORT-CONTRACT.md § Failures; \
         definitions/tables/retry/rules.ml transport; \
         definitions/gateway/paths/upload_resource.ml; \
         definitions/archivist/paths/store_resource.ml";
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
              backend = Answer_lost;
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
                    ("name", `String "Answered twice");
                    ("format", `String "text/plain");
                    ("storageUri", `String "file://uploads/answered-twice.txt");
                    ("bytes", `String "YW5zd2VyZWQgdHdpY2UsIHJlY29yZGVkIG9uY2U=");
                  ];
              returns = None;
              fails = None;
              as_ = Some "sent";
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
                Some
                  [ ("Idempotency-Key", `Assoc [ ("$fresh", `String "key") ]) ];
              answer =
                Some
                  (`Assoc
                     [ ("resourceId", `Assoc [ ("$var", `String "uploaded") ]) ]);
              as_ = Some "lost";
              follows = None;
              waited = None;
            };
          Closed { closed = "lost" };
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
                    ("bytes", `String "YW5zd2VyZWQgdHdpY2UsIHJlY29yZGVkIG9uY2U=");
                    ( "fields",
                      `Assoc
                        [
                          ("name", `String "Answered twice");
                          ("format", `String "text/plain");
                          ( "storageUri",
                            `String "file://uploads/answered-twice.txt" );
                        ] );
                  ];
              turned_away = None;
            };
          Quiet { quiet = 300 };
        ];
    }
