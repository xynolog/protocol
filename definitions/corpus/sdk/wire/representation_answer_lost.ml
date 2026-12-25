open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let var name = `Assoc [ ("$var", `String name) ]
let words = "TGFzIHBhbGFicmFz"

let written =
  [
    ("format", `String "text/plain");
    ("rel", `String "other");
    ("storageUri", `String "file://uploads/sketch.txt");
    ("language", `String "es");
  ]

let added =
  `Assoc
    [
      ( "representation",
        `Assoc
          [
            ("mediaType", `String "text/plain");
            ( "checksum",
              `String
                "609fa4fb22229f55a28047c2183c1507c99b95133c493255767d99cd7440e777"
            );
            ("byteSize", `Int 12);
            ("rel", `String "other");
            ("storageUri", `String "file://uploads/sketch.txt");
            ("language", `String "es");
          ] );
    ]

let sent ~key ~as_ =
  Wire
    {
      wire = "POST /resources/{id}/representations";
      at = None;
      status = Some 202;
      params = Some (`Assoc [ ("id", var "r1") ]);
      body = None;
      token = None;
      headers = Some [ ("Idempotency-Key", key) ];
      answer = Some added;
      as_;
      follows = None;
      waited = None;
    }

let v =
  Author.case Places.Wire "representation-answer-lost"
    {
      about =
        "the addition of a file whose answer never reached the client is sent \
         once more with the key it was first sent with, as an upload is; the \
         repeat is answered with the representation the first made, and the \
         addition resolves with it; nothing is reported";
      source =
        "contract/TRANSPORT-CONTRACT.md § Failures, § Content and the \
         gateway's own operations; definitions/tables/retry/rules.ml \
         transport; definitions/gateway/paths/upload_representation.ml";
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
                    ("resource", var "r1");
                    ("mediaType", `String "image/png");
                    ("bytes", `String "dGhlIHBpY3R1cmU=");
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
              backend = Answer_lost;
              with_ =
                Some
                  [
                    ("wire", `String "POST /resources/{id}/representations");
                    ("times", `Int 1);
                  ];
              turned_away = None;
            };
          Driver
            {
              driver = "put-representation";
              with_ =
                Some
                  (("resource", var "r1") :: ("bytes", `String words) :: written);
              returns = None;
              fails = None;
              as_ = Some "sent";
            };
          sent ~key:(`Assoc [ ("$fresh", `String "key") ]) ~as_:(Some "lost");
          Closed { closed = "lost" };
          sent ~key:(var "key") ~as_:None;
          Settles
            {
              settles = "sent";
              returns = Some added;
              fails = None;
              abandoned = None;
            };
          Backend
            {
              backend = Added;
              with_ =
                Some
                  [
                    ("resource", var "r1");
                    ("bytes", `String words);
                    ("fields", `Assoc written);
                  ];
              turned_away = None;
            };
          Quiet { quiet = 300 };
        ];
    }
