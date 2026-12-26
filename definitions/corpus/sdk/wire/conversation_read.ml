open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let var name = `Assoc [ ("$var", `String name) ]
let recorded_at = `String "2026-01-01T00:00:00.000Z"

let somebody =
  `Assoc
    [
      ("@type", `String "Person");
      ("@id", `String "did:web:example.org:users:ada");
    ]

let model = `List [ `Assoc [ ("name", `String "gemma3:27b") ] ]

let content id checksum =
  `Assoc
    [
      ("resourceId", `String id);
      ("contentChecksum", `String (String.make 64 checksum));
    ]

(* A run that called a tool and has not ended. *)
let run =
  `Assoc
    [
      ("runId", `String "run-1");
      ("answersTurnId", `String "t-1");
      ("given", `List [ content "res-instructions" 'b' ]);
      ("shownFromTurnId", `String "t-1");
      ("by", somebody);
      ("instrument", model);
      ("started", recorded_at);
      ("state", `String "open");
    ]

let conversation =
  `Assoc
    [
      ("conversationId", var "talk1");
      ("title", `String "Where does it begin?");
      ( "turns",
        `List
          [
            `Assoc
              [
                ("turnId", `String "t-1");
                ("message", content "res-asked" 'a');
                ("by", somebody);
                ("added", recorded_at);
              ];
          ] );
      ("runs", `List [ run ]);
    ]

let detail =
  `Assoc
    [
      ("conversationId", var "talk1");
      ("run", run);
      ( "steps",
        `List
          [
            `Assoc
              [
                ("said", `String "I will look for the river.");
                ( "calls",
                  `List
                    [
                      `Assoc
                        [
                          ("callId", `String "call-1");
                          ("tool", `String "match_search");
                          ( "arguments",
                            `Assoc [ ("query", `String "the river") ] );
                          ( "result",
                            `Assoc
                              [
                                ("outcome", `String "returned");
                                ("told", `String "One resource");
                                ("by", somebody);
                                ("returned", recorded_at);
                              ] );
                        ];
                    ] );
                ("by", somebody);
                ("instrument", model);
                ("called", recorded_at);
              ];
          ] );
    ]

let not_found = `Assoc [ ("code", `String "not-found"); ("status", `Int 404) ]

let v =
  Author.case Places.Wire "conversation-read"
    {
      about =
        "a conversation and a run over it are what the gateway answers, and \
         one that is not there fails as not-found";
      source =
        "contract/TRANSPORT-CONTRACT.md § Content and the gateway's own \
         operations; definitions/gateway/paths/get_conversation.ml, \
         definitions/gateway/paths/get_conversation_run.ml";
      planes = None;
      tier = None;
      telemetry = None;
      steps =
        [
          Backend
            {
              backend = Conversation;
              with_ =
                Some [ ("conversation", var "talk1"); ("answer", conversation) ];
              turned_away = None;
            };
          Backend
            {
              backend = Conversation_run;
              with_ =
                Some
                  [
                    ("conversation", var "talk1");
                    ("run", `String "run-1");
                    ("answer", detail);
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
              driver = "conversation";
              with_ = Some [ ("conversation", var "talk1") ];
              returns = Some conversation;
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "GET /conversations/{conversationId}";
              at = None;
              status = Some 200;
              params = Some (`Assoc [ ("conversationId", var "talk1") ]);
              body = None;
              token = Some (var "token");
              headers = None;
              answer = Some conversation;
              as_ = None;
              follows = None;
              waited = None;
            };
          Driver
            {
              driver = "conversation-run";
              with_ =
                Some [ ("conversation", var "talk1"); ("run", `String "run-1") ];
              returns = Some detail;
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "GET /conversations/{conversationId}/runs/{runId}";
              at = None;
              status = Some 200;
              params =
                Some
                  (`Assoc
                     [
                       ("conversationId", var "talk1");
                       ("runId", `String "run-1");
                     ]);
              body = None;
              token = Some (var "token");
              headers = None;
              answer = Some detail;
              as_ = None;
              follows = None;
              waited = None;
            };
          Driver
            {
              driver = "conversation";
              with_ = Some [ ("conversation", var "talk2") ];
              returns = None;
              fails = Some not_found;
              as_ = None;
            };
          Wire
            {
              wire = "GET /conversations/{conversationId}";
              at = None;
              status = Some 404;
              params = Some (`Assoc [ ("conversationId", var "talk2") ]);
              body = None;
              token = Some (var "token");
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Error { error = not_found };
          Driver
            {
              driver = "conversation-run";
              with_ =
                Some [ ("conversation", var "talk1"); ("run", `String "run-2") ];
              returns = None;
              fails = Some not_found;
              as_ = None;
            };
          Wire
            {
              wire = "GET /conversations/{conversationId}/runs/{runId}";
              at = None;
              status = Some 404;
              params =
                Some
                  (`Assoc
                     [
                       ("conversationId", var "talk1");
                       ("runId", `String "run-2");
                     ]);
              body = None;
              token = Some (var "token");
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Error { error = not_found };
        ];
    }
