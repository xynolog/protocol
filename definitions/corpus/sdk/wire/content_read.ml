open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Wire "content-read"
    {
      about =
        "a resource's bytes are read unchanged with their media type, whole or \
         as a stream; its description is what the gateway answers; its \
         annotations are what the gateway answers; its anchored text is what \
         the gateway answers, the text or that there is none yet; a resource \
         that is not there fails as not-found; and a read of anchored text the \
         gateway refuses fails as a refused read of a description does";
      source =
        "contract/TRANSPORT-CONTRACT.md § Content and the gateway's own \
         operations; definitions/gateway/paths/get_resource_representation.ml, \
         definitions/gateway/paths/get_resource_json_ld.ml, \
         definitions/gateway/paths/get_resource_annotations.ml, \
         definitions/gateway/paths/get_resource_anchored_text.ml";
      planes = None;
      tier = None;
      telemetry = None;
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
          Let
            {
              let_ =
                [
                  ( "annotations",
                    `Assoc
                      [
                        ( "annotations",
                          `List
                            [
                              `Assoc
                                [
                                  ( "@context",
                                    `String "http://www.w3.org/ns/anno.jsonld"
                                  );
                                  ("type", `String "Annotation");
                                  ("id", `Assoc [ ("$var", `String "a1") ]);
                                  ("motivation", `String "highlighting");
                                  ( "target",
                                    `Assoc
                                      [
                                        ( "source",
                                          `Assoc [ ("$var", `String "r1") ] );
                                      ] );
                                  ("created", `String "2026-01-01T00:00:00.000Z");
                                ];
                            ] );
                        ("total", `Int 1);
                      ] );
                ];
            };
          Let
            {
              let_ =
                [
                  ( "anchored",
                    `Assoc
                      [
                        ("kind", `String "extracted");
                        ("method", `String "ocr");
                        ("pdfClass", `String "C");
                        ( "ocrConfidence",
                          `Assoc
                            [
                              ("mean", `Float 91.5);
                              ("lowConfidenceWords", `Int 1);
                              ("totalWords", `Int 6);
                            ] );
                        ("unreadPages", `List [ `Int 2 ]);
                        ("text", `String "Ada Lovelace wrote the first program.");
                        ( "items",
                          `List
                            [
                              `Assoc
                                [
                                  ("start", `Int 0);
                                  ("end", `Int 19);
                                  ("page", `Int 1);
                                  ("x", `Int 72);
                                  ("y", `Int 700);
                                  ("width", `Int 190);
                                  ("height", `Int 12);
                                ];
                              `Assoc
                                [
                                  ("start", `Int 19);
                                  ("end", `Int 37);
                                  ("page", `Int 1);
                                  ("x", `Int 72);
                                  ("y", `Int 680);
                                  ("width", `Int 180);
                                  ("height", `Int 12);
                                ];
                            ] );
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
                    ("annotations", `Assoc [ ("$var", `String "annotations") ]);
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
                    ("answer", `Assoc [ ("$var", `String "anchored") ]);
                  ];
              turned_away = None;
            };
          Backend
            {
              backend = Anchored_text;
              with_ =
                Some
                  [
                    ("resource", `Assoc [ ("$var", `String "r3") ]);
                    ("answer", `Assoc [ ("kind", `String "not-yet") ]);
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
              driver = "get";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r1") ]) ];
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
                Some (`Assoc [ ("id", `Assoc [ ("$var", `String "r1") ]) ]);
              body = None;
              token = Some (`Assoc [ ("$var", `String "token") ]);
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
                Some (`Assoc [ ("id", `Assoc [ ("$var", `String "r1") ]) ]);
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
              returns = Some (`Assoc [ ("$var", `String "graph") ]);
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "GET /resources/{id}/jsonld";
              at = None;
              status = Some 200;
              params =
                Some (`Assoc [ ("id", `Assoc [ ("$var", `String "r1") ]) ]);
              body = None;
              token = Some (`Assoc [ ("$var", `String "token") ]);
              headers = None;
              answer = Some (`Assoc [ ("$var", `String "graph") ]);
              as_ = None;
              follows = None;
              waited = None;
            };
          Driver
            {
              driver = "annotations";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r1") ]) ];
              returns = Some (`Assoc [ ("$var", `String "annotations") ]);
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "GET /resources/{id}/annotations";
              at = None;
              status = Some 200;
              params =
                Some (`Assoc [ ("id", `Assoc [ ("$var", `String "r1") ]) ]);
              body = None;
              token = Some (`Assoc [ ("$var", `String "token") ]);
              headers = None;
              answer = Some (`Assoc [ ("$var", `String "annotations") ]);
              as_ = None;
              follows = None;
              waited = None;
            };
          Driver
            {
              driver = "anchored-text";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r1") ]) ];
              returns = Some (`Assoc [ ("$var", `String "anchored") ]);
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "GET /resources/{id}/anchored-text";
              at = None;
              status = Some 200;
              params =
                Some (`Assoc [ ("id", `Assoc [ ("$var", `String "r1") ]) ]);
              body = None;
              token = Some (`Assoc [ ("$var", `String "token") ]);
              headers = None;
              answer = Some (`Assoc [ ("$var", `String "anchored") ]);
              as_ = None;
              follows = None;
              waited = None;
            };
          Driver
            {
              driver = "anchored-text";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r3") ]) ];
              returns = Some (`Assoc [ ("kind", `String "not-yet") ]);
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "GET /resources/{id}/anchored-text";
              at = None;
              status = Some 200;
              params =
                Some (`Assoc [ ("id", `Assoc [ ("$var", `String "r3") ]) ]);
              body = None;
              token = None;
              headers = None;
              answer = Some (`Assoc [ ("kind", `String "not-yet") ]);
              as_ = None;
              follows = None;
              waited = None;
            };
          Driver
            {
              driver = "get";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r2") ]) ];
              returns = None;
              fails =
                Some
                  (`Assoc
                     [ ("code", `String "not-found"); ("status", `Int 404) ]);
              as_ = None;
            };
          Wire
            {
              wire = "GET /resources/{id}";
              at = None;
              status = Some 404;
              params =
                Some (`Assoc [ ("id", `Assoc [ ("$var", `String "r2") ]) ]);
              body = None;
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Error
            {
              error =
                `Assoc [ ("code", `String "not-found"); ("status", `Int 404) ];
            };
          Driver
            {
              driver = "graph";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r2") ]) ];
              returns = None;
              fails =
                Some
                  (`Assoc
                     [ ("code", `String "not-found"); ("status", `Int 404) ]);
              as_ = None;
            };
          Wire
            {
              wire = "GET /resources/{id}/jsonld";
              at = None;
              status = Some 404;
              params =
                Some (`Assoc [ ("id", `Assoc [ ("$var", `String "r2") ]) ]);
              body = None;
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Error
            {
              error =
                `Assoc [ ("code", `String "not-found"); ("status", `Int 404) ];
            };
          Driver
            {
              driver = "annotations";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r2") ]) ];
              returns = None;
              fails =
                Some
                  (`Assoc
                     [ ("code", `String "not-found"); ("status", `Int 404) ]);
              as_ = None;
            };
          Wire
            {
              wire = "GET /resources/{id}/annotations";
              at = None;
              status = Some 404;
              params =
                Some (`Assoc [ ("id", `Assoc [ ("$var", `String "r2") ]) ]);
              body = None;
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Error
            {
              error =
                `Assoc [ ("code", `String "not-found"); ("status", `Int 404) ];
            };
          Backend
            {
              backend = Refuse;
              with_ =
                Some
                  [
                    ("wire", `String "GET /resources/{id}/anchored-text");
                    ("status", `Int 404);
                    ("body", `Assoc [ ("error", `String "Resource not found") ]);
                    ("times", `Int 1);
                  ];
              turned_away = None;
            };
          Driver
            {
              driver = "anchored-text";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r2") ]) ];
              returns = None;
              fails =
                Some
                  (`Assoc
                     [ ("code", `String "not-found"); ("status", `Int 404) ]);
              as_ = None;
            };
          Wire
            {
              wire = "GET /resources/{id}/anchored-text";
              at = None;
              status = Some 404;
              params =
                Some (`Assoc [ ("id", `Assoc [ ("$var", `String "r2") ]) ]);
              body = None;
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Error
            {
              error =
                `Assoc [ ("code", `String "not-found"); ("status", `Int 404) ];
            };
        ];
    }
