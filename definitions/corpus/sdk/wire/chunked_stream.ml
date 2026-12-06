open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/sdk/wire" "chunked-stream"
    {
      about =
        "a stream arriving a byte at a time, its lines, its blank lines and \
         its characters split across reads, delivers every frame whole";
      source =
        "contract/TRANSPORT-HTTP.md § Wire framing and client parser \
         obligations";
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
                              ("name", `String "naïve — 日本語 😀");
                              ("representations", `List []);
                            ] );
                        ("lastSequence", `Int 1);
                      ] );
                ];
            };
          Backend
            {
              backend = Rechunk;
              with_ = Some [ ("bytes", `Int 1) ];
              turned_away = None;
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
                          `String "beckon:focus";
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
              at = Some Live;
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
                             `String "beckon:focus";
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
          Driver
            {
              driver = "listen";
              with_ = Some [ ("channel", `String "beckon:focus") ];
              returns = None;
              fails = None;
              as_ = None;
            };
          Backend
            {
              backend = Emit;
              with_ =
                Some
                  [
                    ("channel", `String "beckon:focus");
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "a-1");
                          ("resourceId", `String "res-1");
                        ] );
                  ];
              turned_away = None;
            };
          Frame
            {
              frame = "beckon:focus";
              is =
                `Assoc
                  [
                    ( "payload",
                      `Assoc
                        [
                          ("annotationId", `String "a-1");
                          ("resourceId", `String "res-1");
                          ("_userId", `Assoc [ ("$var", `String "participant") ]);
                          ( "_roles",
                            `Assoc [ ("$var", `String "participantRoles") ] );
                        ] );
                  ];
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
              headers = None;
              answer = None;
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
        ];
    }
