open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/sdk/wire" "attach-gate"
    {
      about =
        "a request is not sent before the stream that carries its reply is \
         open: it waits for the stream, inside its own deadline";
      source =
        "contract/TRANSPORT-CONTRACT.md § Requests; contract/TRANSPORT-HTTP.md \
         § Connection lifecycle; specs/src/client/timing.json \
         busRequestTimeoutMs";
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
          Backend
            {
              backend = Hold;
              with_ = Some [ ("wire", `String "POST /bus/subscribe") ];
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
              at = Some Arrival;
              status = None;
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
              as_ = Some "stream";
              follows = None;
              waited = None;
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
          Quiet { quiet = 300 };
          Backend { backend = Release; with_ = None; turned_away = None };
          State { state = Open };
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
              headers = None;
              answer = None;
              as_ = None;
              follows = Some "stream";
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
        ];
    }
