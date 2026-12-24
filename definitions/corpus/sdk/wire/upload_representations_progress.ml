open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Wire "upload-representations-progress"
    {
      about =
        "an upload that carries further files reports them as one: how much of \
         all their bytes has gone and how much there is, never less than it \
         last said, and all of it by the time the upload resolves";
      source =
        "contract/TRANSPORT-CONTRACT.md § Content and the gateway's own \
         operations; definitions/gateway/paths/upload_resource.ml";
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
              driver = "upload";
              with_ =
                Some
                  [
                    ("name", `String "Every byte of three");
                    ("format", `String "image/png");
                    ( "storageUri",
                      `String "file://uploads/progress-of-three.png" );
                    ( "bytes",
                      `String
                        "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8gISIjJCUmJygpKissLS4vMDEyMzQ1Njc4OTo7PD0+P0BBQkNERUZHSElKS0xNTk9QUVJTVFVWV1hZWltcXV5fYGFiY2RlZmdoaWprbG1ub3BxcnN0dXZ3eHl6e3x9fn+AgYKDhIWGh4iJiouMjY6PkJGSk5SVlpeYmZqbnJ2en6ChoqOkpaanqKmqq6ytrq+wsbKztLW2t7i5uru8vb6/wMHCw8TFxsfIycrLzM3Oz9DR0tPU1dbX2Nna29zd3t/g4eLj5OXm5+jp6uvs7e7v8PHy8/T19vf4+fr7/P3+/w=="
                    );
                    ( "representations",
                      `List
                        [
                          `Assoc
                            [
                              ("bytes", `String "AAECA/79/P8=");
                              ("format", `String "application/vnd.apple.drawing");
                              ("rel", `String "source");
                              ( "storageUri",
                                `String
                                  "file://uploads/progress-of-three.drawing" );
                            ];
                          `Assoc
                            [
                              ("bytes", `String "TGFzIHBhbGFicmFz");
                              ("format", `String "text/plain");
                              ("rel", `String "other");
                              ( "storageUri",
                                `String "file://uploads/progress-of-three.txt"
                              );
                            ];
                        ] );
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
        ];
    }
