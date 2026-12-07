open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Wire "emit-answer-lost"
    {
      about =
        "a request's emit the gateway accepted, whose answer never reached the \
         client, is sent again inside emitRetry with the key and the envelope \
         it was first sent with; the gateway answers the repeat as it answered \
         the first, and the request resolves with the response of its reply";
      source =
        "contract/TRANSPORT-HTTP.md § Emitting; \
         definitions/gateway/paths/emit_on_bus.ml; \
         definitions/tables/client/timing.ml emitRetry";
      planes = None;
      tier = None;
      telemetry = None;
      steps =
        [
          Let
            {
              let_ =
                [
                  ( "response",
                    `Assoc
                      [
                        ( "resource",
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "r");
                              ("name", `String "r");
                              ("representations", `List []);
                            ] );
                        ("lastSequence", `Int 1);
                      ] );
                ];
            };
          Backend
            {
              backend = Listen;
              with_ =
                Some
                  [
                    ("channels", `List [ `String "browse:resource-requested" ]);
                  ];
              turned_away = None;
            };
          Driver
            {
              driver = "open";
              with_ =
                Some
                  [
                    ( "channels",
                      `List
                        [
                          `String "browse:resource-failed";
                          `String "browse:resource-result";
                        ] );
                    ( "timing",
                      `Assoc
                        [
                          ("reconnectMs", `Int 50);
                          ("lazyRemoveMs", `Int 50);
                          ( "emitRetry",
                            `Assoc
                              [
                                ("attempts", `Int 2);
                                ("initialDelayMs", `Int 10);
                                ("maxDelayMs", `Int 10);
                              ] );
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
                       ( "global",
                         `List
                           [
                             `String "browse:resource-failed";
                             `String "browse:resource-result";
                           ] );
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
                Some [ ("wire", `String "POST /bus/emit"); ("times", `Int 1) ];
              turned_away = None;
            };
          Driver
            {
              driver = "request";
              with_ =
                Some
                  [
                    ("operation", `String "browse:resource-requested");
                    ( "payload",
                      `Assoc
                        [ ("resourceId", `Assoc [ ("$var", `String "r1") ]) ] );
                    ("timeoutMs", `Int 10000);
                  ];
              returns = None;
              fails = None;
              as_ = Some "asked";
            };
          Wire
            {
              wire = "POST /bus/emit";
              at = None;
              status = Some 202;
              params = None;
              body =
                Some
                  (`Assoc
                     [
                       ("channel", `String "browse:resource-requested");
                       ( "payload",
                         `Assoc
                           [ ("resourceId", `Assoc [ ("$var", `String "r1") ]) ]
                       );
                       ("correlationId", `Assoc [ ("$var", `String "cid") ]);
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                     ]);
              token = None;
              headers =
                Some
                  [ ("Idempotency-Key", `Assoc [ ("$fresh", `String "key") ]) ];
              answer = Some (`Assoc [ ("$var", `String "accepted") ]);
              as_ = Some "lost";
              follows = None;
              waited = None;
            };
          Closed { closed = "lost" };
          Wire
            {
              wire = "POST /bus/emit";
              at = None;
              status = Some 202;
              params = None;
              body =
                Some
                  (`Assoc
                     [
                       ("channel", `String "browse:resource-requested");
                       ( "payload",
                         `Assoc
                           [ ("resourceId", `Assoc [ ("$var", `String "r1") ]) ]
                       );
                       ("correlationId", `Assoc [ ("$var", `String "cid") ]);
                       ("clientId", `Assoc [ ("$var", `String "clientId") ]);
                     ]);
              token = None;
              headers =
                Some [ ("Idempotency-Key", `Assoc [ ("$var", `String "key") ]) ];
              answer = Some (`Assoc [ ("$var", `String "accepted") ]);
              as_ = None;
              follows = None;
              waited = None;
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "browse:resource-result");
                    ("correlationId", `Assoc [ ("$var", `String "cid") ]);
                    ( "payload",
                      `Assoc
                        [
                          ("response", `Assoc [ ("$var", `String "response") ]);
                        ] );
                  ];
              turned_away = None;
            };
          Settles
            {
              settles = "asked";
              returns =
                Some
                  (`Assoc
                     [ ("response", `Assoc [ ("$var", `String "response") ]) ]);
              fails = None;
              abandoned = None;
            };
          Quiet { quiet = 300 };
        ];
    }
