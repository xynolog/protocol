open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/sdk/wire" "overlap-dedup"
    {
      about =
        "while a changed subscription is handed from the old stream to the \
         new, both carry a reply and the client delivers it once";
      source =
        "contract/TRANSPORT-CONTRACT.md § The three classes; \
         contract/TRANSPORT-HTTP.md § Abort discipline, § Delivering a frame \
         once; specs/src/client/timing.json lingerMs";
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
              as_ = Some "old";
              follows = None;
              waited = None;
            };
          State { state = Open };
          Driver
            {
              driver = "listen";
              with_ = Some [ ("channel", `String "browse:resource-result") ];
              returns = None;
              fails = None;
              as_ = None;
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
          Driver
            {
              driver = "subscribe-resource";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r1") ]) ];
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
                             `String "browse:resource-failed";
                             `String "browse:resource-result";
                           ] );
                       ( "scoped",
                         `List
                           [
                             `Assoc
                               [
                                 ("scope", `Assoc [ ("$var", `String "r1") ]);
                                 ( "channels",
                                   `Assoc
                                     [
                                       ("$var", `String "resourceScopedChannels");
                                     ] );
                               ];
                           ] );
                       ( "pendingReplies",
                         `List [ `Assoc [ ("$var", `String "cid") ] ] );
                     ]);
              token = None;
              headers = None;
              answer = None;
              as_ = Some "new";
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
          Carried
            {
              carried = "old";
              is =
                `Assoc
                  [
                    ("channel", `String "browse:resource-result");
                    ("payload", `Assoc [ ("$var", `String "_") ]);
                    ("correlationId", `Assoc [ ("$var", `String "cid") ]);
                  ];
            };
          Carried
            {
              carried = "new";
              is =
                `Assoc
                  [
                    ("channel", `String "browse:resource-result");
                    ("payload", `Assoc [ ("$var", `String "_") ]);
                    ("correlationId", `Assoc [ ("$var", `String "cid") ]);
                  ];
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
          Frame
            {
              frame = "browse:resource-result";
              is =
                `Assoc
                  [
                    ("payload", `Assoc [ ("$var", `String "_") ]);
                    ("correlationId", `Assoc [ ("$var", `String "cid") ]);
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
              as_ = Some "again";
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
                       ("correlationId", `Assoc [ ("$var", `String "cid2") ]);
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
                    ("correlationId", `Assoc [ ("$var", `String "cid2") ]);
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
              settles = "again";
              returns =
                Some
                  (`Assoc
                     [ ("response", `Assoc [ ("$var", `String "response") ]) ]);
              fails = None;
              abandoned = None;
            };
          Frame
            {
              frame = "browse:resource-result";
              is =
                `Assoc
                  [
                    ("payload", `Assoc [ ("$var", `String "_") ]);
                    ("correlationId", `Assoc [ ("$var", `String "cid2") ]);
                  ];
            };
        ];
    }
