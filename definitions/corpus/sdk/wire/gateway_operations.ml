open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let v =
  Author.case Places.Wire "gateway-operations"
    {
      about =
        "each gateway operation is one request to its own path, carrying the \
         client's token, and resolves with what the gateway answered";
      source =
        "contract/TRANSPORT-CONTRACT.md § Content and the gateway's own \
         operations; definitions/gateway/paths: get_health.ml, get_status.ml, \
         get_current_user.ml, create_media_token.ml, \
         get_protected_resource_metadata.ml";
      planes = None;
      tier = None;
      telemetry = None;
      steps =
        [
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
              driver = "health";
              with_ = None;
              returns = Some (`Assoc [ ("$var", `String "health") ]);
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "GET /api/health";
              at = None;
              status = Some 200;
              params = None;
              body = None;
              token = None;
              headers = None;
              answer = Some (`Assoc [ ("$var", `String "health") ]);
              as_ = None;
              follows = None;
              waited = None;
            };
          Driver
            {
              driver = "status";
              with_ = None;
              returns = Some (`Assoc [ ("$var", `String "status") ]);
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "GET /api/status";
              at = None;
              status = Some 200;
              params = None;
              body = None;
              token = Some (`Assoc [ ("$var", `String "token") ]);
              headers = None;
              answer = Some (`Assoc [ ("$var", `String "status") ]);
              as_ = None;
              follows = None;
              waited = None;
            };
          Driver
            {
              driver = "current-user";
              with_ = None;
              returns = Some (`Assoc [ ("$var", `String "user") ]);
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "GET /api/users/me";
              at = None;
              status = Some 200;
              params = None;
              body = None;
              token = Some (`Assoc [ ("$var", `String "token") ]);
              headers = None;
              answer = Some (`Assoc [ ("$var", `String "user") ]);
              as_ = None;
              follows = None;
              waited = None;
            };
          Driver
            {
              driver = "protected-resource-metadata";
              with_ = None;
              returns = Some (`Assoc [ ("$var", `String "metadata") ]);
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "GET /.well-known/oauth-protected-resource";
              at = None;
              status = Some 200;
              params = None;
              body = None;
              token = None;
              headers = None;
              answer = Some (`Assoc [ ("$var", `String "metadata") ]);
              as_ = None;
              follows = None;
              waited = None;
            };
          Driver
            {
              driver = "media-token";
              with_ = Some [ ("resource", `Assoc [ ("$var", `String "r1") ]) ];
              returns = Some (`Assoc [ ("$var", `String "media") ]);
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "POST /api/tokens/media";
              at = None;
              status = Some 200;
              params = None;
              body =
                Some
                  (`Assoc [ ("resourceId", `Assoc [ ("$var", `String "r1") ]) ]);
              token = Some (`Assoc [ ("$var", `String "token") ]);
              headers = None;
              answer = Some (`Assoc [ ("$var", `String "media") ]);
              as_ = None;
              follows = None;
              waited = None;
            };
        ];
    }
