open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

(* What the content was made with. *)
let used =
  `List
    [
      `Assoc
        [
          ("name", `String "gemma3:27b");
          ("provider", `String "ollama");
          ( "settings",
            `Assoc [ ("temperature", `Float 0.7); ("maxTokens", `Int 500) ] );
        ];
    ]

let v =
  Author.case Places.Wire "content-upload"
    {
      about =
        "an upload carries its bytes unchanged with each field under its own \
         name, and resolves with the id the gateway answers";
      source =
        "contract/TRANSPORT-CONTRACT.md § Content and the gateway's own \
         operations; definitions/gateway/paths/upload_resource.ml";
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
              driver = "put";
              with_ =
                Some
                  [
                    ("name", `String "Every byte");
                    ("format", `String "image/png");
                    ("storageUri", `String "file://uploads/every-byte.png");
                    ( "bytes",
                      `String
                        "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8gISIjJCUmJygpKissLS4vMDEyMzQ1Njc4OTo7PD0+P0BBQkNERUZHSElKS0xNTk9QUVJTVFVWV1hZWltcXV5fYGFiY2RlZmdoaWprbG1ub3BxcnN0dXZ3eHl6e3x9fn+AgYKDhIWGh4iJiouMjY6PkJGSk5SVlpeYmZqbnJ2en6ChoqOkpaanqKmqq6ytrq+wsbKztLW2t7i5uru8vb6/wMHCw8TFxsfIycrLzM3Oz9DR0tPU1dbX2Nna29zd3t/g4eLj5OXm5+jp6uvs7e7v8PHy8/T19vf4+fr7/P3+/w=="
                    );
                    ("language", `String "en");
                    ("entityTypes", `List [ `String "Person"; `String "Place" ]);
                    ("sourceResourceId", `String "res-source");
                    ("sourceAnnotationId", `String "ann-source");
                    ("generationPrompt", `String "a prompt");
                    ("jobId", `String "job-1");
                    ("attempt", `Int 2);
                    ("isDraft", `Bool true);
                    ( "originatedFrom",
                      `Assoc
                        [
                          ( "address",
                            `String "https://example.org/pictures?name=every" );
                          ("learned", `String "given");
                        ] );
                    ("instrument", used);
                  ];
              returns =
                Some
                  (`Assoc
                     [ ("resourceId", `Assoc [ ("$var", `String "uploaded") ]) ]);
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "POST /resources";
              at = None;
              status = Some 202;
              params = None;
              body = None;
              token = Some (`Assoc [ ("$var", `String "token") ]);
              headers = None;
              answer =
                Some
                  (`Assoc
                     [ ("resourceId", `Assoc [ ("$var", `String "uploaded") ]) ]);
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
                    ("resource", `Assoc [ ("$var", `String "uploaded") ]);
                    ( "bytes",
                      `String
                        "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8gISIjJCUmJygpKissLS4vMDEyMzQ1Njc4OTo7PD0+P0BBQkNERUZHSElKS0xNTk9QUVJTVFVWV1hZWltcXV5fYGFiY2RlZmdoaWprbG1ub3BxcnN0dXZ3eHl6e3x9fn+AgYKDhIWGh4iJiouMjY6PkJGSk5SVlpeYmZqbnJ2en6ChoqOkpaanqKmqq6ytrq+wsbKztLW2t7i5uru8vb6/wMHCw8TFxsfIycrLzM3Oz9DR0tPU1dbX2Nna29zd3t/g4eLj5OXm5+jp6uvs7e7v8PHy8/T19vf4+fr7/P3+/w=="
                    );
                    ( "fields",
                      `Assoc
                        [
                          ("name", `String "Every byte");
                          ("format", `String "image/png");
                          ("storageUri", `String "file://uploads/every-byte.png");
                          ("language", `String "en");
                          ("entityTypes", `String "[\"Person\",\"Place\"]");
                          ("sourceResourceId", `String "res-source");
                          ("sourceAnnotationId", `String "ann-source");
                          ("generationPrompt", `String "a prompt");
                          ("jobId", `String "job-1");
                          ("attempt", `String "2");
                          ("isDraft", `String "true");
                          ( "originatedFrom",
                            `Assoc
                              [
                                ( "$json",
                                  `Assoc
                                    [
                                      ( "address",
                                        `String
                                          "https://example.org/pictures?name=every"
                                      );
                                      ("learned", `String "given");
                                    ] );
                              ] );
                          ("instrument", `Assoc [ ("$json", used) ]);
                        ] );
                  ];
              turned_away = None;
            };
          Driver
            {
              driver = "get";
              with_ =
                Some [ ("resource", `Assoc [ ("$var", `String "uploaded") ]) ];
              returns =
                Some
                  (`Assoc
                     [
                       ("contentType", `String "image/png");
                       ( "bytes",
                         `String
                           "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8gISIjJCUmJygpKissLS4vMDEyMzQ1Njc4OTo7PD0+P0BBQkNERUZHSElKS0xNTk9QUVJTVFVWV1hZWltcXV5fYGFiY2RlZmdoaWprbG1ub3BxcnN0dXZ3eHl6e3x9fn+AgYKDhIWGh4iJiouMjY6PkJGSk5SVlpeYmZqbnJ2en6ChoqOkpaanqKmqq6ytrq+wsbKztLW2t7i5uru8vb6/wMHCw8TFxsfIycrLzM3Oz9DR0tPU1dbX2Nna29zd3t/g4eLj5OXm5+jp6uvs7e7v8PHy8/T19vf4+fr7/P3+/w=="
                       );
                     ]);
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "GET /resources/{id}";
              at = None;
              status = Some 200;
              params =
                Some
                  (`Assoc [ ("id", `Assoc [ ("$var", `String "uploaded") ]) ]);
              body = None;
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
        ];
    }
