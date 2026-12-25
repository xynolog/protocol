open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let var name = `Assoc [ ("$var", `String name) ]
let refused = `Assoc [ ("code", `String "conflict"); ("status", `Int 409) ]

let v =
  Author.case Places.Wire "representation-refused"
    {
      about =
        "the addition of a file that is refused, since another file is where \
         it would go, fails as conflict, and is not sent again";
      source =
        "contract/TRANSPORT-CONTRACT.md § Failures, § Content and the \
         gateway's own operations; definitions/tables/retry/rules.ml \
         transport; definitions/gateway/paths/upload_representation.ml";
      planes = None;
      tier = None;
      telemetry = None;
      steps =
        [
          Driver
            {
              driver = "open";
              with_ = Some [ ("channels", `List [ `String "beckon:focus" ]) ];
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
              body = None;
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
              backend = Refuse;
              with_ =
                Some
                  [
                    ("wire", `String "POST /resources/{id}/representations");
                    ("status", `Int 409);
                    ( "body",
                      `Assoc
                        [
                          ( "error",
                            `String
                              "Another file is at this storage URI: \
                               file://uploads/sketch.drawing" );
                        ] );
                    ("times", `Int 1);
                  ];
              turned_away = None;
            };
          Driver
            {
              driver = "put-representation";
              with_ =
                Some
                  [
                    ("resource", var "r1");
                    ("bytes", `String "AAECA/79/P8=");
                    ("format", `String "application/vnd.apple.drawing");
                    ("rel", `String "source");
                    ("storageUri", `String "file://uploads/sketch.drawing");
                  ];
              returns = None;
              fails = Some refused;
              as_ = None;
            };
          Wire
            {
              wire = "POST /resources/{id}/representations";
              at = None;
              status = Some 409;
              params = Some (`Assoc [ ("id", var "r1") ]);
              body = None;
              token = None;
              headers = None;
              answer = None;
              as_ = None;
              follows = None;
              waited = None;
            };
          Error { error = refused };
          Quiet { quiet = 300 };
        ];
    }
