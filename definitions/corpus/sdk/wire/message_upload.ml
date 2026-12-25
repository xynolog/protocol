open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let var name = `Assoc [ ("$var", `String name) ]

(* What the answer was written with. *)
let used =
  `List
    [
      `Assoc
        [
          ("name", `String "gemma3:27b");
          ("provider", `String "ollama");
          ("settings", `Assoc [ ("temperature", `Float 0.7) ]);
        ];
    ]

let v =
  Author.case Places.Wire "message-upload"
    {
      about =
        "a message is uploaded to its turn's own path, with its bytes \
         unchanged and each field under its own name, those of the turn it \
         answers among them, and resolves with the id of the resource the \
         message is";
      source =
        "contract/TRANSPORT-CONTRACT.md § Content and the gateway's own \
         operations; definitions/gateway/paths/upload_message.ml";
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
                       ("clientId", var "clientId");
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
              driver = "put-message";
              with_ =
                Some
                  [
                    ("conversation", var "talk1");
                    ("turn", `String "t-1");
                    ("name", `String "Where does it begin?");
                    ("format", `String "text/markdown");
                    ("bytes", `String "V2hlcmUgZG9lcyB0aGUgcml2ZXIgYmVnaW4/Cg==");
                  ];
              returns = Some (`Assoc [ ("resourceId", var "asked") ]);
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "PUT /conversations/{conversationId}/turns/{turnId}";
              at = None;
              status = Some 202;
              params =
                Some
                  (`Assoc
                     [
                       ("conversationId", var "talk1"); ("turnId", `String "t-1");
                     ]);
              body = None;
              token = Some (var "token");
              headers = None;
              answer = Some (`Assoc [ ("resourceId", var "asked") ]);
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
                    ("resource", var "asked");
                    ("bytes", `String "V2hlcmUgZG9lcyB0aGUgcml2ZXIgYmVnaW4/Cg==");
                    ( "fields",
                      `Assoc
                        [
                          ("name", `String "Where does it begin?");
                          ("format", `String "text/markdown");
                        ] );
                  ];
              turned_away = None;
            };
          Driver
            {
              driver = "put-message";
              with_ =
                Some
                  [
                    ("conversation", var "talk1");
                    ("turn", `String "t-2");
                    ("name", `String "In the hills");
                    ("format", `String "text/markdown");
                    ("bytes", `String "SXQgYmVnaW5zIGluIHRoZSBoaWxscy4K");
                    ("priorTurnId", `String "t-1");
                    ("runId", `String "run-1");
                    ("instrument", used);
                  ];
              returns = Some (`Assoc [ ("resourceId", var "answered") ]);
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "PUT /conversations/{conversationId}/turns/{turnId}";
              at = None;
              status = Some 202;
              params =
                Some
                  (`Assoc
                     [
                       ("conversationId", var "talk1"); ("turnId", `String "t-2");
                     ]);
              body = None;
              token = Some (var "token");
              headers = None;
              answer = Some (`Assoc [ ("resourceId", var "answered") ]);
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
                    ("resource", var "answered");
                    ("bytes", `String "SXQgYmVnaW5zIGluIHRoZSBoaWxscy4K");
                    ( "fields",
                      `Assoc
                        [
                          ("name", `String "In the hills");
                          ("format", `String "text/markdown");
                          ("priorTurnId", `String "t-1");
                          ("runId", `String "run-1");
                          ("instrument", `Assoc [ ("$json", used) ]);
                        ] );
                  ];
              turned_away = None;
            };
        ];
    }
