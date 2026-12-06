open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/sdk/wire" "upload-credential-renewed"
    {
      about =
        "an upload refused 401 asks the client's refresher once and is sent \
         again whole with the token it gives and the key it was first sent \
         with; it resolves as if never refused, and nothing is reported";
      source =
        "contract/TRANSPORT-CONTRACT.md § A refused credential, § Content and \
         the gateway's own operations";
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
                    ( "renewals",
                      `List
                        [
                          `Assoc [ ("$var", `String "token2") ];
                          `String "never-asked";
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
                       ("global", `List [ `String "beckon:focus" ]);
                       ("scoped", `List []);
                       ("pendingReplies", `List []);
                     ]);
              token = Some (`Assoc [ ("$var", `String "token") ]);
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          State { state = Open };
          Backend
            {
              backend = Refuse;
              with_ =
                Some
                  [
                    ("wire", `String "POST /resources");
                    ("status", `Int 401);
                    ( "headers",
                      `Assoc
                        [
                          ( "WWW-Authenticate",
                            `String
                              "Bearer error=\"invalid_token\", \
                               resource_metadata=\"http://gateway.test/.well-known/oauth-protected-resource\""
                          );
                        ] );
                    ("body", `Assoc [ ("error", `String "Invalid token") ]);
                    ("times", `Int 1);
                  ];
              turned_away = None;
            };
          Driver
            {
              driver = "put";
              with_ =
                Some
                  [
                    ("name", `String "Renewed");
                    ("format", `String "text/plain");
                    ("storageUri", `String "file://uploads/renewed.txt");
                    ("bytes", `String "c2VudCB0d2ljZSwga2VwdCBvbmNl");
                  ];
              returns =
                Some
                  (`Assoc
                     [ ("resourceId", `Assoc [ ("$var", `String "uploaded") ]) ]);
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "POST /resources";
              at = None;
              status = Some 401;
              params = None;
              body = None;
              token = Some (`Assoc [ ("$var", `String "token") ]);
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
              token = Some (`Assoc [ ("$var", `String "token2") ]);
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
          Backend
            {
              backend = Uploaded;
              with_ =
                Some
                  [
                    ("resource", `Assoc [ ("$var", `String "uploaded") ]);
                    ("bytes", `String "c2VudCB0d2ljZSwga2VwdCBvbmNl");
                    ( "fields",
                      `Assoc
                        [
                          ("name", `String "Renewed");
                          ("format", `String "text/plain");
                          ("storageUri", `String "file://uploads/renewed.txt");
                        ] );
                  ];
              turned_away = None;
            };
          Quiet { quiet = 300 };
        ];
    }
