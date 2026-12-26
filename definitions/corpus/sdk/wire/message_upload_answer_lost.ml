open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let var name = `Assoc [ ("$var", `String name) ]

(* The message as it is sent, each time. *)
let sent ?as_ () =
  Wire
    {
      wire = "PUT /conversations/{conversationId}/turns/{turnId}";
      at = None;
      status = Some 202;
      params =
        Some
          (`Assoc [ ("conversationId", var "talk1"); ("turnId", `String "t-1") ]);
      body = None;
      token = Some (var "token");
      headers = None;
      answer = Some (`Assoc [ ("resourceId", var "said") ]);
      as_;
      follows = None;
      waited = None;
    }

let v =
  Author.case Places.Wire "message-upload-answer-lost"
    {
      about =
        "a message the gateway answered, whose answer never reached the \
         client, is sent once more to the same turn; the repeat is answered \
         with the resource the first made, and the upload resolves with its \
         id; nothing is reported";
      source =
        "contract/TRANSPORT-CONTRACT.md § Failures; \
         definitions/tables/retry/rules.ml transport; \
         definitions/gateway/paths/upload_message.ml";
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
          Backend
            {
              backend = Answer_lost;
              with_ =
                Some
                  [
                    ( "wire",
                      `String
                        "PUT /conversations/{conversationId}/turns/{turnId}" );
                    ("times", `Int 1);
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
                    ("turn", `String "t-1");
                    ("name", `String "Said once");
                    ("format", `String "text/plain");
                    ("bytes", `String "YW5zd2VyZWQgdHdpY2UsIHJlY29yZGVkIG9uY2U=");
                  ];
              returns = None;
              fails = None;
              as_ = Some "sent";
            };
          sent ~as_:"lost" ();
          Closed { closed = "lost" };
          sent ();
          Settles
            {
              settles = "sent";
              returns = Some (`Assoc [ ("resourceId", var "said") ]);
              fails = None;
              abandoned = None;
            };
          Quiet { quiet = 300 };
        ];
    }
