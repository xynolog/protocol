open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case "conformance/sdk/wire" "telemetry"
    {
      about =
        "a client that exports sends the spans and the count the SDK telemetry \
         table lists, each of its kind and carrying its attributes, and \
         nothing else under their names; and delivers a frame sent in no trace \
         in the trace of the bus.recv span it recorded, and a frame sent in a \
         trace in that trace";
      source =
        "contract/TRANSPORT-CONTRACT.md § Telemetry; \
         specs/src/sdk-telemetry/telemetry.json; contract/EVENT-BUS.md § Trace \
         context on a relayed frame";
      planes = Some [ In_process ];
      tier = None;
      telemetry = Some Recorded;
      steps =
        [
          Let
            {
              let_ =
                [
                  ( "graph",
                    `Assoc
                      [
                        ( "resource",
                          `Assoc
                            [
                              ("@context", `String "https://schema.org/");
                              ("@id", `String "described");
                              ("name", `String "Described");
                              ("representations", `List []);
                            ] );
                        ("annotations", `List []);
                      ] );
                ];
            };
          Backend
            {
              backend = Content;
              with_ =
                Some
                  [
                    ("resource", `Assoc [ ("$var", `String "r1") ]);
                    ("mediaType", `String "image/png");
                    ( "bytes",
                      `String
                        "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8gISIjJCUmJygpKissLS4vMDEyMzQ1Njc4OTo7PD0+P0BBQkNERUZHSElKS0xNTk9QUVJTVFVWV1hZWltcXV5fYGFiY2RlZmdoaWprbG1ub3BxcnN0dXZ3eHl6e3x9fn+AgYKDhIWGh4iJiouMjY6PkJGSk5SVlpeYmZqbnJ2en6ChoqOkpaanqKmqq6ytrq+wsbKztLW2t7i5uru8vb6/wMHCw8TFxsfIycrLzM3Oz9DR0tPU1dbX2Nna29zd3t/g4eLj5OXm5+jp6uvs7e7v8PHy8/T19vf4+fr7/P3+/w=="
                    );
                  ];
              turned_away = None;
            };
          Backend
            {
              backend = Description;
              with_ =
                Some
                  [
                    ("resource", `Assoc [ ("$var", `String "r1") ]);
                    ("graph", `Assoc [ ("$var", `String "graph") ]);
                  ];
              turned_away = None;
            };
          Backend
            {
              backend = Annotations;
              with_ =
                Some
                  [
                    ("resource", `Assoc [ ("$var", `String "r1") ]);
                    ( "annotations",
                      `Assoc [ ("annotations", `List []); ("total", `Int 0) ] );
                  ];
              turned_away = None;
            };
          Backend
            {
              backend = Anchored_text;
              with_ =
                Some
                  [
                    ("resource", `Assoc [ ("$var", `String "r1") ]);
                    ("answer", `Assoc [ ("kind", `String "no-map") ]);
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
              at = Some Live;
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
                    ("payload", `Assoc [ ("$var", `String "_") ]);
                    ("trace", `Assoc [ ("$var", `String "_") ]);
                  ];
            };
          Backend
            {
              backend = Carry;
              with_ =
                Some
                  [
                    ( "frame",
                      `Assoc
                        [
                          ("channel", `String "beckon:focus");
                          ( "payload",
                            `Assoc
                              [
                                ("annotationId", `String "a-2");
                                ("resourceId", `String "res-1");
                                ( "_userId",
                                  `Assoc [ ("$var", `String "participant") ] );
                                ( "_roles",
                                  `Assoc
                                    [ ("$var", `String "participantRoles") ] );
                                ( "_trace",
                                  `Assoc
                                    [
                                      ( "traceparent",
                                        `String
                                          "00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-01"
                                      );
                                    ] );
                              ] );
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
                    ("payload", `Assoc [ ("$var", `String "_") ]);
                    ("trace", `Assoc [ ("$var", `String "_") ]);
                  ];
            };
          Driver
            {
              driver = "emit";
              with_ =
                Some
                  [
                    ("channel", `String "beckon:sparkle");
                    ("payload", `Assoc [ ("annotationId", `String "a-2") ]);
                  ];
              returns = None;
              fails = None;
              as_ = None;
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
                       ("channel", `String "beckon:sparkle");
                       ("payload", `Assoc [ ("annotationId", `String "a-2") ]);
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
              driver = "put";
              with_ =
                Some
                  [
                    ("name", `String "Every byte");
                    ("format", `String "image/png");
                    ("storageUri", `String "file://uploads/telemetry.png");
                    ( "bytes",
                      `String
                        "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8gISIjJCUmJygpKissLS4vMDEyMzQ1Njc4OTo7PD0+P0BBQkNERUZHSElKS0xNTk9QUVJTVFVWV1hZWltcXV5fYGFiY2RlZmdoaWprbG1ub3BxcnN0dXZ3eHl6e3x9fn+AgYKDhIWGh4iJiouMjY6PkJGSk5SVlpeYmZqbnJ2en6ChoqOkpaanqKmqq6ytrq+wsbKztLW2t7i5uru8vb6/wMHCw8TFxsfIycrLzM3Oz9DR0tPU1dbX2Nna29zd3t/g4eLj5OXm5+jp6uvs7e7v8PHy8/T19vf4+fr7/P3+/w=="
                    );
                  ];
              returns =
                Some
                  (`Assoc [ ("resourceId", `Assoc [ ("$var", `String "_") ]) ]);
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
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Driver
            {
              driver = "get";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r1") ]) ];
              returns = None;
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "GET /resources/{id}";
              at = None;
              status = Some 200;
              params = None;
              body = None;
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Driver
            {
              driver = "get-stream";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r1") ]) ];
              returns = None;
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "GET /resources/{id}";
              at = None;
              status = Some 200;
              params = None;
              body = None;
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Driver
            {
              driver = "graph";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r1") ]) ];
              returns = None;
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "GET /resources/{id}/jsonld";
              at = None;
              status = Some 200;
              params = None;
              body = None;
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Driver
            {
              driver = "annotations";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r1") ]) ];
              returns = None;
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "GET /resources/{id}/annotations";
              at = None;
              status = Some 200;
              params = None;
              body = None;
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Driver
            {
              driver = "anchored-text";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r1") ]) ];
              returns = None;
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "GET /resources/{id}/anchored-text";
              at = None;
              status = Some 200;
              params = None;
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
