open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let var name = `Assoc [ ("$var", `String name) ]

let v =
  Author.case Places.Wire "given-text-upload"
    {
      about =
        "a text a model is given is uploaded with its bytes unchanged and the \
         word for which text it is, and resolves with the id of the resource \
         it is";
      source =
        "contract/TRANSPORT-CONTRACT.md § Content and the gateway's own \
         operations; definitions/gateway/paths/upload_given_text.ml";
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
              driver = "put-given-text";
              with_ =
                Some
                  [
                    ("madeAs", `String "instructions");
                    ("bytes", `String "QW5zd2VyIGluIG9uZSBzZW50ZW5jZS4K");
                  ];
              returns = Some (`Assoc [ ("resourceId", var "instructions") ]);
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "POST /conversations/given";
              at = None;
              status = Some 202;
              params = None;
              body = None;
              token = Some (var "token");
              headers = None;
              answer = Some (`Assoc [ ("resourceId", var "instructions") ]);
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
                    ("resource", var "instructions");
                    ("bytes", `String "QW5zd2VyIGluIG9uZSBzZW50ZW5jZS4K");
                    ("fields", `Assoc [ ("madeAs", `String "instructions") ]);
                  ];
              turned_away = None;
            };
          Driver
            {
              driver = "put-given-text";
              with_ =
                Some
                  [
                    ("madeAs", `String "tool-definitions");
                    ("bytes", `String "W3sibmFtZSI6Im1hdGNoX3NlYXJjaCJ9XQ==");
                  ];
              returns = Some (`Assoc [ ("resourceId", var "tools") ]);
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "POST /conversations/given";
              at = None;
              status = Some 202;
              params = None;
              body = None;
              token = Some (var "token");
              headers = None;
              answer = Some (`Assoc [ ("resourceId", var "tools") ]);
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
                    ("resource", var "tools");
                    ("bytes", `String "W3sibmFtZSI6Im1hdGNoX3NlYXJjaCJ9XQ==");
                    ("fields", `Assoc [ ("madeAs", `String "tool-definitions") ]);
                  ];
              turned_away = None;
            };
        ];
    }
