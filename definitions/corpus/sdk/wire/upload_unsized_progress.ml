open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Wire "upload-unsized-progress"
    {
      about =
        "an upload whose source states no length reports how much has gone and \
         never how much there is, never less than it last said, and all of it \
         by the time the upload resolves";
      source =
        "contract/TRANSPORT-CONTRACT.md § Content and the gateway's own \
         operations; definitions/schemas/client/types/byte_source.ml; \
         definitions/schemas/client/types/upload_progress.ml";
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
              driver = "upload-unsized";
              with_ =
                Some
                  [
                    ("name", `String "No length stated");
                    ("format", `String "text/plain");
                    ("storageUri", `String "file://uploads/no-length-stated.txt");
                    ( "bytes",
                      `String "bm8gbGVuZ3RoIHN0YXRlZCwgZXZlcnkgYnl0ZSBzZW50" );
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
              headers = None;
              answer =
                Some
                  (`Assoc
                     [ ("resourceId", `Assoc [ ("$var", `String "uploaded") ]) ]);
              as_ = None;
              follows = None;
              waited = None;
            };
          Progress { progress = "sent" };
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
                    ( "bytes",
                      `String "bm8gbGVuZ3RoIHN0YXRlZCwgZXZlcnkgYnl0ZSBzZW50" );
                    ( "fields",
                      `Assoc
                        [
                          ("name", `String "No length stated");
                          ("format", `String "text/plain");
                          ( "storageUri",
                            `String "file://uploads/no-length-stated.txt" );
                        ] );
                  ];
              turned_away = None;
            };
        ];
    }
