open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/sdk/wire" "read-unanswered"
    {
      about =
        "a read whose connection closed with no answer is sent once more, and \
         resolves with what the gateway answers it; nothing is reported";
      source =
        "contract/TRANSPORT-CONTRACT.md § Failures; \
         specs/src/client/timing.json requestRetryPauseMs";
      planes = None;
      tier = None;
      telemetry = None;
      steps =
        [
          Backend
            {
              backend = Content;
              with_ =
                Some
                  [
                    ("resource", `Assoc [ ("$var", `String "r1") ]);
                    ("mediaType", `String "text/plain");
                    ("bytes", `String "c2VudCB0d2ljZSwgcmVhZCBvbmNl");
                  ];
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
          Backend
            {
              backend = Unanswered;
              with_ =
                Some
                  [ ("wire", `String "GET /resources/{id}"); ("times", `Int 1) ];
              turned_away = None;
            };
          Driver
            {
              driver = "get";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r1") ]) ];
              returns =
                Some
                  (`Assoc
                     [
                       ("contentType", `String "text/plain");
                       ("bytes", `String "c2VudCB0d2ljZSwgcmVhZCBvbmNl");
                     ]);
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "GET /resources/{id}";
              at = Some Arrival;
              status = None;
              params =
                Some (`Assoc [ ("id", `Assoc [ ("$var", `String "r1") ]) ]);
              body = None;
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Wire
            {
              wire = "GET /resources/{id}";
              at = None;
              status = Some 200;
              params =
                Some (`Assoc [ ("id", `Assoc [ ("$var", `String "r1") ]) ]);
              body = None;
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Quiet { quiet = 300 };
        ];
    }
