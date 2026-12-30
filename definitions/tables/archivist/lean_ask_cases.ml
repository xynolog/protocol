(* Lean writes this (lean/WriteAskCases.lean), and nobody else does. *)

open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Archivist_lean_ask_cases

let v =
  Author.table "archivist" "lean-ask-cases" ~stamp
    {
      comment =
        "More of what archivist/ask-cases.json has, of the `resources` there, \
         which Lean writes of what the Archivist accepts (ARCHIVIST.md § \
         Conversations). Each case is here for a way to be wrong that no case \
         by hand notices, and `why` says which. `axioms` names what of Lean's \
         would be wrong.";
      cases =
        [
          {
            why =
              "something else comes of Conversation.needRun with `·.runId = r` \
               always so, or of Conversation.Command.says, at \
               `.conversationCallTools q, .conversationToolsCalled p`, with \
               `q.runId = p.runId` always so";
            axioms =
              [
                "Xynolog.Conversation.needRun";
                "Xynolog.Conversation.Command.says";
              ];
            events =
              [
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000001001");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("conversationId", `String "by-lean-1");
                          ( "message",
                            `Assoc
                              [
                                ( "contentChecksum",
                                  `String
                                    "nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn"
                                );
                                ("resourceId", `String "note");
                              ] );
                          ("turnId", `String "q");
                        ] );
                    ("timestamp", `String "2026-03-03T09:01:00.000Z");
                    ("type", `String "yield:turn-added");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000001002");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("answersTurnId", `String "q");
                          ("conversationId", `String "by-lean-1");
                          ("given", `List []);
                          ("runId", `String "r");
                          ("shownFromTurnId", `String "q");
                        ] );
                    ("timestamp", `String "2026-03-03T09:02:00.000Z");
                    ("type", `String "conversation:run-started");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000001003");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "calls",
                            `List
                              [
                                `Assoc
                                  [
                                    ("arguments", `Assoc [ ("limit", `Int 5) ]);
                                    ("callId", `String "k");
                                    ("tool", `String "browse_resources");
                                  ];
                              ] );
                          ("conversationId", `String "by-lean-1");
                          ("runId", `String "r");
                        ] );
                    ("timestamp", `String "2026-03-03T09:03:00.000Z");
                    ("type", `String "conversation:tools-called");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
              ];
            asked =
              {
                operation = "conversation:call-tools";
                user_id = "did:web:kestrel-harbour.example:users:ada";
                payload =
                  `Assoc
                    [
                      ( "calls",
                        `List
                          [
                            `Assoc
                              [
                                ("arguments", `Assoc [ ("limit", `Int 5) ]);
                                ("callId", `String "k");
                                ("tool", `String "browse_resources");
                              ];
                          ] );
                      ("conversationId", `String "by-lean-1");
                      ("runId", `String "gone");
                    ];
              };
            comes_to =
              Refused
                { refusal = "run-not-found"; filled = [ ("runId", "gone") ] };
          };
          {
            why =
              "something else comes of Conversation.Command.says, at \
               `.conversationStartRun q, .conversationRunStarted p`, with \
               `q.answersTurnId = p.answersTurnId` always so";
            axioms = [ "Xynolog.Conversation.Command.says" ];
            events =
              [
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000002001");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("conversationId", `String "by-lean-2");
                          ( "message",
                            `Assoc
                              [
                                ( "contentChecksum",
                                  `String
                                    "nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn"
                                );
                                ("resourceId", `String "note");
                              ] );
                          ("turnId", `String "q");
                        ] );
                    ("timestamp", `String "2026-03-03T09:01:00.000Z");
                    ("type", `String "yield:turn-added");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000002002");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("answersTurnId", `String "q");
                          ("conversationId", `String "by-lean-2");
                          ("given", `List []);
                          ("runId", `String "r");
                          ("shownFromTurnId", `String "q");
                        ] );
                    ("timestamp", `String "2026-03-03T09:02:00.000Z");
                    ("type", `String "conversation:run-started");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
              ];
            asked =
              {
                operation = "conversation:start-run";
                user_id = "did:web:kestrel-harbour.example:users:ada";
                payload =
                  `Assoc
                    [
                      ("answersTurnId", `String "gone");
                      ("conversationId", `String "by-lean-2");
                      ("givenResourceIds", `List []);
                      ("runId", `String "r");
                      ("shownFromTurnId", `String "q");
                    ];
              };
            comes_to =
              Refused
                {
                  refusal = "id-taken";
                  filled = [ ("id", "r"); ("kind", "run") ];
                };
          };
          {
            why =
              "something else comes of Conversation.Command.says, at \
               `.conversationStartRun q, .conversationRunStarted p`, with \
               `q.shownFromTurnId = p.shownFromTurnId` always so";
            axioms = [ "Xynolog.Conversation.Command.says" ];
            events =
              [
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000003001");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("conversationId", `String "by-lean-3");
                          ( "message",
                            `Assoc
                              [
                                ( "contentChecksum",
                                  `String
                                    "nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn"
                                );
                                ("resourceId", `String "note");
                              ] );
                          ("turnId", `String "q");
                        ] );
                    ("timestamp", `String "2026-03-03T09:01:00.000Z");
                    ("type", `String "yield:turn-added");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000003002");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("answersTurnId", `String "q");
                          ("conversationId", `String "by-lean-3");
                          ("given", `List []);
                          ("runId", `String "r");
                          ("shownFromTurnId", `String "q");
                        ] );
                    ("timestamp", `String "2026-03-03T09:02:00.000Z");
                    ("type", `String "conversation:run-started");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
              ];
            asked =
              {
                operation = "conversation:start-run";
                user_id = "did:web:kestrel-harbour.example:users:ada";
                payload =
                  `Assoc
                    [
                      ("answersTurnId", `String "q");
                      ("conversationId", `String "by-lean-3");
                      ("givenResourceIds", `List []);
                      ("runId", `String "r");
                      ("shownFromTurnId", `String "gone");
                    ];
              };
            comes_to =
              Refused
                {
                  refusal = "id-taken";
                  filled = [ ("id", "r"); ("kind", "run") ];
                };
          };
          {
            why =
              "something else comes of Conversation.Command.says, at \
               `.conversationStartRun q, .conversationRunStarted p`, with \
               `q.callsShownFromTurnId = p.callsShownFromTurnId` always so";
            axioms = [ "Xynolog.Conversation.Command.says" ];
            events =
              [
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000004001");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("conversationId", `String "by-lean-4");
                          ( "message",
                            `Assoc
                              [
                                ( "contentChecksum",
                                  `String
                                    "nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn"
                                );
                                ("resourceId", `String "note");
                              ] );
                          ("turnId", `String "q");
                        ] );
                    ("timestamp", `String "2026-03-03T09:01:00.000Z");
                    ("type", `String "yield:turn-added");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000004002");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("answersTurnId", `String "q");
                          ("conversationId", `String "by-lean-4");
                          ("given", `List []);
                          ("runId", `String "r");
                          ("shownFromTurnId", `String "q");
                        ] );
                    ("timestamp", `String "2026-03-03T09:02:00.000Z");
                    ("type", `String "conversation:run-started");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
              ];
            asked =
              {
                operation = "conversation:start-run";
                user_id = "did:web:kestrel-harbour.example:users:ada";
                payload =
                  `Assoc
                    [
                      ("answersTurnId", `String "q");
                      ("callsShownFromTurnId", `String "gone");
                      ("conversationId", `String "by-lean-4");
                      ("givenResourceIds", `List []);
                      ("runId", `String "r");
                      ("shownFromTurnId", `String "q");
                    ];
              };
            comes_to =
              Refused
                {
                  refusal = "id-taken";
                  filled = [ ("id", "r"); ("kind", "run") ];
                };
          };
          {
            why =
              "something else comes of Conversation.Command.says, at \
               `.yieldAddTurn q, .yieldTurnAdded p`, with `q.priorTurnId = \
               p.priorTurnId` always so";
            axioms = [ "Xynolog.Conversation.Command.says" ];
            events =
              [
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000005001");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("conversationId", `String "by-lean-5");
                          ( "message",
                            `Assoc
                              [
                                ( "contentChecksum",
                                  `String
                                    "nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn"
                                );
                                ("resourceId", `String "note");
                              ] );
                          ("turnId", `String "q");
                        ] );
                    ("timestamp", `String "2026-03-03T09:01:00.000Z");
                    ("type", `String "yield:turn-added");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000005002");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("answersTurnId", `String "q");
                          ("conversationId", `String "by-lean-5");
                          ("given", `List []);
                          ("runId", `String "r");
                          ("shownFromTurnId", `String "q");
                        ] );
                    ("timestamp", `String "2026-03-03T09:02:00.000Z");
                    ("type", `String "conversation:run-started");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000005003");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("conversationId", `String "by-lean-5");
                          ( "message",
                            `Assoc
                              [
                                ( "contentChecksum",
                                  `String
                                    "nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn"
                                );
                                ("resourceId", `String "note");
                              ] );
                          ("runId", `String "r");
                          ("turnId", `String "a");
                        ] );
                    ("timestamp", `String "2026-03-03T09:03:00.000Z");
                    ("type", `String "yield:turn-added");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
              ];
            asked =
              {
                operation = "yield:add-turn";
                user_id = "did:web:kestrel-harbour.example:users:ada";
                payload =
                  `Assoc
                    [
                      ("conversationId", `String "by-lean-5");
                      ("priorTurnId", `String "meanwhile");
                      ("resourceId", `String "note");
                      ("runId", `String "r");
                      ("turnId", `String "a");
                    ];
              };
            comes_to =
              Refused
                {
                  refusal = "id-taken";
                  filled = [ ("id", "a"); ("kind", "turn") ];
                };
          };
          {
            why =
              "something else comes of Conversation.startRun with `needShown c \
               q.callsShownFromTurnId q.answersTurnId` looked at before \
               `needShown c q.shownFromTurnId q.answersTurnId`";
            axioms = [ "Xynolog.Conversation.startRun" ];
            events =
              [
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000006001");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("conversationId", `String "by-lean-6");
                          ( "message",
                            `Assoc
                              [
                                ( "contentChecksum",
                                  `String
                                    "nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn"
                                );
                                ("resourceId", `String "note");
                              ] );
                          ("turnId", `String "q");
                        ] );
                    ("timestamp", `String "2026-03-03T09:01:00.000Z");
                    ("type", `String "yield:turn-added");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000006002");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("conversationId", `String "by-lean-6");
                          ( "message",
                            `Assoc
                              [
                                ( "contentChecksum",
                                  `String
                                    "nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn"
                                );
                                ("resourceId", `String "note");
                              ] );
                          ("turnId", `String "a");
                        ] );
                    ("timestamp", `String "2026-03-03T09:02:00.000Z");
                    ("type", `String "yield:turn-added");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000006003");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("conversationId", `String "by-lean-6");
                          ( "message",
                            `Assoc
                              [
                                ( "contentChecksum",
                                  `String
                                    "nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn"
                                );
                                ("resourceId", `String "note");
                              ] );
                          ("turnId", `String "q2");
                        ] );
                    ("timestamp", `String "2026-03-03T09:03:00.000Z");
                    ("type", `String "yield:turn-added");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
              ];
            asked =
              {
                operation = "conversation:start-run";
                user_id = "did:web:kestrel-harbour.example:users:ada";
                payload =
                  `Assoc
                    [
                      ("answersTurnId", `String "q2");
                      ("callsShownFromTurnId", `String "a");
                      ("conversationId", `String "by-lean-6");
                      ("givenResourceIds", `List [ `String "instructions" ]);
                      ("runId", `String "r");
                      ("shownFromTurnId", `String "q");
                    ];
              };
            comes_to =
              Refused
                {
                  refusal = "shown-elsewhere";
                  filled = [ ("answersTurnId", "q2"); ("turnId", "q") ];
                };
          };
          {
            why =
              "something else comes of Conversation.Command.says, at \
               `.conversationCallTools q, .conversationToolsCalled p`, with \
               `q.said = p.said` always so";
            axioms = [ "Xynolog.Conversation.Command.says" ];
            events =
              [
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000007001");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("conversationId", `String "by-lean-7");
                          ( "message",
                            `Assoc
                              [
                                ( "contentChecksum",
                                  `String
                                    "nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn"
                                );
                                ("resourceId", `String "note");
                              ] );
                          ("turnId", `String "q");
                        ] );
                    ("timestamp", `String "2026-03-03T09:01:00.000Z");
                    ("type", `String "yield:turn-added");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000007002");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("answersTurnId", `String "q");
                          ("conversationId", `String "by-lean-7");
                          ("given", `List []);
                          ("runId", `String "r");
                          ("shownFromTurnId", `String "q");
                        ] );
                    ("timestamp", `String "2026-03-03T09:02:00.000Z");
                    ("type", `String "conversation:run-started");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000007003");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "calls",
                            `List
                              [
                                `Assoc
                                  [
                                    ("arguments", `Assoc [ ("limit", `Int 5) ]);
                                    ("callId", `String "k");
                                    ("tool", `String "browse_resources");
                                  ];
                              ] );
                          ("conversationId", `String "by-lean-7");
                          ("runId", `String "r");
                        ] );
                    ("timestamp", `String "2026-03-03T09:03:00.000Z");
                    ("type", `String "conversation:tools-called");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
              ];
            asked =
              {
                operation = "conversation:call-tools";
                user_id = "did:web:kestrel-harbour.example:users:ada";
                payload =
                  `Assoc
                    [
                      ( "calls",
                        `List
                          [
                            `Assoc
                              [
                                ("arguments", `Assoc [ ("limit", `Int 5) ]);
                                ("callId", `String "k");
                                ("tool", `String "browse_resources");
                              ];
                          ] );
                      ("conversationId", `String "by-lean-7");
                      ("runId", `String "r");
                      ("said", `String "I will look.");
                    ];
              };
            comes_to =
              Refused
                {
                  refusal = "id-taken";
                  filled = [ ("id", "k"); ("kind", "call") ];
                };
          };
          {
            why =
              "something else comes of Conversation.Command.says, at \
               `.conversationReturnTool q, .conversationToolReturned p`, with \
               `q.runId = p.runId` always so";
            axioms = [ "Xynolog.Conversation.Command.says" ];
            events =
              [
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000008001");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("conversationId", `String "by-lean-8");
                          ( "message",
                            `Assoc
                              [
                                ( "contentChecksum",
                                  `String
                                    "nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn"
                                );
                                ("resourceId", `String "note");
                              ] );
                          ("turnId", `String "q");
                        ] );
                    ("timestamp", `String "2026-03-03T09:01:00.000Z");
                    ("type", `String "yield:turn-added");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000008002");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("answersTurnId", `String "q");
                          ("conversationId", `String "by-lean-8");
                          ("given", `List []);
                          ("runId", `String "r");
                          ("shownFromTurnId", `String "q");
                        ] );
                    ("timestamp", `String "2026-03-03T09:02:00.000Z");
                    ("type", `String "conversation:run-started");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000008003");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                    ( "payload",
                      `Assoc
                        [
                          ( "calls",
                            `List
                              [
                                `Assoc
                                  [
                                    ("arguments", `Assoc []);
                                    ("callId", `String "k");
                                    ("tool", `String "browse_resources");
                                  ];
                              ] );
                          ("conversationId", `String "by-lean-8");
                          ("runId", `String "r");
                        ] );
                    ("timestamp", `String "2026-03-03T09:03:00.000Z");
                    ("type", `String "conversation:tools-called");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000008004");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 4) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("callId", `String "k");
                          ("conversationId", `String "by-lean-8");
                          ("outcome", `String "returned");
                          ("runId", `String "r");
                          ("told", `String "Found one.");
                        ] );
                    ("timestamp", `String "2026-03-03T09:04:00.000Z");
                    ("type", `String "conversation:tool-returned");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
              ];
            asked =
              {
                operation = "conversation:return-tool";
                user_id = "did:web:kestrel-harbour.example:users:ada";
                payload =
                  `Assoc
                    [
                      ("callId", `String "k");
                      ("conversationId", `String "by-lean-8");
                      ("outcome", `String "returned");
                      ("runId", `String "gone");
                      ("told", `String "Found one.");
                    ];
              };
            comes_to =
              Refused
                { refusal = "run-not-found"; filled = [ ("runId", "gone") ] };
          };
          {
            why =
              "something else comes of Conversation.Command.says, at \
               `.conversationEndRun q, .conversationRunEnded p`, with \
               `q.reason = p.reason` always so";
            axioms = [ "Xynolog.Conversation.Command.says" ];
            events =
              [
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000009001");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("conversationId", `String "by-lean-9");
                          ( "message",
                            `Assoc
                              [
                                ( "contentChecksum",
                                  `String
                                    "nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn"
                                );
                                ("resourceId", `String "note");
                              ] );
                          ("turnId", `String "q");
                        ] );
                    ("timestamp", `String "2026-03-03T09:01:00.000Z");
                    ("type", `String "yield:turn-added");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000009002");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("answersTurnId", `String "q");
                          ("conversationId", `String "by-lean-9");
                          ("given", `List []);
                          ("runId", `String "r");
                          ("shownFromTurnId", `String "q");
                        ] );
                    ("timestamp", `String "2026-03-03T09:02:00.000Z");
                    ("type", `String "conversation:run-started");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000009003");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("conversationId", `String "by-lean-9");
                          ("outcome", `String "failed");
                          ("runId", `String "r");
                        ] );
                    ("timestamp", `String "2026-03-03T09:03:00.000Z");
                    ("type", `String "conversation:run-ended");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
              ];
            asked =
              {
                operation = "conversation:end-run";
                user_id = "did:web:kestrel-harbour.example:users:ada";
                payload =
                  `Assoc
                    [
                      ("conversationId", `String "by-lean-9");
                      ("outcome", `String "failed");
                      ("reason", `String "the model was unavailable");
                      ("runId", `String "r");
                    ];
              };
            comes_to =
              Refused { refusal = "run-over"; filled = [ ("runId", "r") ] };
          };
          {
            why =
              "something else comes of Conversation.Command.says, at \
               `.conversationEndRun q, .conversationRunEnded p`, with `q.runId \
               = p.runId` always so";
            axioms = [ "Xynolog.Conversation.Command.says" ];
            events =
              [
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000010001");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("conversationId", `String "by-lean-10");
                          ( "message",
                            `Assoc
                              [
                                ( "contentChecksum",
                                  `String
                                    "nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn"
                                );
                                ("resourceId", `String "note");
                              ] );
                          ("turnId", `String "a");
                        ] );
                    ("timestamp", `String "2026-03-03T09:01:00.000Z");
                    ("type", `String "yield:turn-added");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000010002");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("answersTurnId", `String "a");
                          ("conversationId", `String "by-lean-10");
                          ( "given",
                            `List
                              [
                                `Assoc
                                  [
                                    ( "contentChecksum",
                                      `String
                                        "iiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiii"
                                    );
                                    ("resourceId", `String "instructions");
                                  ];
                              ] );
                          ("runId", `String "r");
                          ("shownFromTurnId", `String "q");
                        ] );
                    ("timestamp", `String "2026-03-03T09:02:00.000Z");
                    ("type", `String "conversation:run-started");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
                `Assoc
                  [
                    ("id", `String "00000000-0000-4000-9000-000000010003");
                    ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
                    ( "payload",
                      `Assoc
                        [
                          ("conversationId", `String "by-lean-10");
                          ("outcome", `String "failed");
                          ("runId", `String "r");
                        ] );
                    ("timestamp", `String "2026-03-03T09:03:00.000Z");
                    ("type", `String "conversation:run-ended");
                    ( "userId",
                      `String "did:web:kestrel-harbour.example:users:ada" );
                    ("version", `Int 1);
                  ];
              ];
            asked =
              {
                operation = "conversation:end-run";
                user_id = "did:web:kestrel-harbour.example:users:ada";
                payload =
                  `Assoc
                    [
                      ("conversationId", `String "by-lean-10");
                      ("outcome", `String "failed");
                      ("runId", `String "gone");
                    ];
              };
            comes_to =
              Refused
                { refusal = "run-not-found"; filled = [ ("runId", "gone") ] };
          };
        ];
    }
