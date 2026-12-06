open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/sdk/wire" "upload-keyed"
    {
      about =
        "every upload carries an Idempotency-Key of its own, never another \
         upload's";
      source =
        "contract/TRANSPORT-CONTRACT.md § Content and the gateway's own \
         operations; specs/src/paths/upload-resource.json";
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
          Driver
            {
              driver = "put";
              with_ =
                Some
                  [
                    ("name", `String "One");
                    ("format", `String "text/plain");
                    ("storageUri", `String "file://uploads/one.txt");
                    ("bytes", `String "b25lIHVwbG9hZA==");
                  ];
              returns =
                Some
                  (`Assoc [ ("resourceId", `Assoc [ ("$var", `String "one") ]) ]);
              fails = None;
              as_ = None;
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
                  [
                    ("Idempotency-Key", `Assoc [ ("$fresh", `String "oneKey") ]);
                  ];
              answer =
                Some
                  (`Assoc [ ("resourceId", `Assoc [ ("$var", `String "one") ]) ]);
              as_ = None;
              follows = None;
              waited = None;
            };
          Driver
            {
              driver = "put";
              with_ =
                Some
                  [
                    ("name", `String "Another");
                    ("format", `String "text/plain");
                    ("storageUri", `String "file://uploads/another.txt");
                    ("bytes", `String "YW5vdGhlciB1cGxvYWQ=");
                  ];
              returns =
                Some
                  (`Assoc
                     [ ("resourceId", `Assoc [ ("$var", `String "another") ]) ]);
              fails = None;
              as_ = None;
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
                  [
                    ( "Idempotency-Key",
                      `Assoc [ ("$fresh", `String "anotherKey") ] );
                  ];
              answer =
                Some
                  (`Assoc
                     [ ("resourceId", `Assoc [ ("$var", `String "another") ]) ]);
              as_ = None;
              follows = None;
              waited = None;
            };
          Quiet { quiet = 300 };
        ];
    }
