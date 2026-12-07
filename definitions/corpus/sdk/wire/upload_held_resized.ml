open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Wire "upload-held-resized"
    {
      about =
        "a held file whose size changed after the upload's first sending, \
         which went unanswered, fails the upload as error when it is to be \
         sent again: one upload has one length, the size the file had when it \
         began, so the client sends it no more and reports the failure on the \
         error stream";
      source =
        "contract/TRANSPORT-CONTRACT.md § Content and the gateway's own \
         operations; definitions/schemas/client/types/byte_source.ml; \
         definitions/schemas/client/types/upload_progress.ml; \
         definitions/gateway/paths/upload_resource.ml";
      planes = None;
      tier = None;
      telemetry = None;
      steps =
        [
          Backend
            {
              backend = Hold;
              with_ = Some [ ("wire", `String "POST /resources") ];
              turned_away = None;
            };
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
              driver = "upload-held";
              with_ =
                Some
                  [
                    ("file", `String "resized");
                    ("name", `String "Resized");
                    ("format", `String "text/plain");
                    ("storageUri", `String "file://uploads/resized.txt");
                    ( "bytes",
                      `String "aGVsZCwgdGhlbiByZXNpemVkIHVuZGVyIGl0cyB1cGxvYWQ="
                    );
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
          Driver
            {
              driver = "resize-held";
              with_ =
                Some
                  [
                    ("file", `String "resized");
                    ( "bytes",
                      `String
                        "aGVsZCwgdGhlbiByZXNpemVkIHVuZGVyIGl0cyB1cGxvYWQsIGFuZCBsb25nZXIgZm9yIGl0"
                    );
                  ];
              returns = None;
              fails = None;
              as_ = None;
            };
          Backend { backend = Cut; with_ = None; turned_away = None };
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
          Settles
            {
              settles = "sent";
              returns = None;
              fails = Some (`Assoc [ ("code", `String "error") ]);
              abandoned = None;
            };
          Error { error = `Assoc [ ("code", `String "error") ] };
          Quiet { quiet = 300 };
        ];
    }
