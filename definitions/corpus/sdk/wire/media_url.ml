open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let var name = `Assoc [ ("$var", `String name) ]

(* The resource's picture, and its SHA-256. *)
let picture = "dGhlIHBpY3R1cmU="

let picture_checksum =
  "01064c082a57b792544bbb6d2cb9cef502a54cfd915642ad70fcbd562758afdd"

(* The client is asked for the picture's address, which it calls [url]. It
   asks the gateway for a media token, which is answered [token], good for
   [seconds]. *)
let asked ~url ~token ~seconds =
  [
    Driver
      {
        driver = "media-url";
        with_ =
          Some
            [ ("resource", var "r1"); ("checksum", `String picture_checksum) ];
        returns = Some (`Assoc [ ("url", url); ("expiresInSeconds", seconds) ]);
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
            (`Assoc
               [
                 ("resourceId", var "r1"); ("checksum", `String picture_checksum);
               ]);
        token = Some (var "token");
        headers = None;
        answer =
          Some (`Assoc [ ("token", token); ("expiresInSeconds", seconds) ]);
        as_ = None;
        follows = None;
        waited = None;
      };
  ]

let v =
  Author.case Places.Wire "media-url"
    {
      about =
        "the address of one file of a resource is made of the token the \
         gateway mints for that file, and opens it for a player given the \
         address and nothing else; with it comes how long it is good for, as \
         the gateway said it; and one asked for again is made of the new token";
      source =
        "contract/TRANSPORT-CONTRACT.md § Content and the gateway's own \
         operations; contract/TRANSPORT-HTTP.md § An address that opens one \
         file; definitions/gateway/paths: create_media_token.ml, \
         get_resource_representation_with_media_token.ml";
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
                    ("bytes", `String picture);
                  ];
              turned_away = None;
            };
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
        ]
        @ asked ~url:(var "address") ~token:(var "media")
            ~seconds:(var "seconds")
        @ [
            Backend
              {
                backend = Address_opened;
                with_ =
                  Some
                    [
                      ("url", var "address");
                      ("mediaType", `String "image/png");
                      ("bytes", `String picture);
                    ];
                turned_away = None;
              };
            Wire
              {
                wire = "GET /api/resources/{id}";
                at = None;
                status = Some 200;
                params =
                  Some
                    (`Assoc
                       [
                         ("id", var "r1");
                         ("checksum", `String picture_checksum);
                         ("token", var "media");
                       ]);
                body = None;
                token = None;
                headers = None;
                answer = None;
                as_ = None;
                follows = None;
                waited = None;
              };
            (* A gateway whose tokens are good for less than this one's. *)
            Backend
              {
                backend = Refuse;
                with_ =
                  Some
                    [
                      ("wire", `String "POST /api/tokens/media");
                      ("status", `Int 200);
                      ( "body",
                        `Assoc
                          [
                            ("token", `String "a.shorter.one");
                            ("expiresInSeconds", `Int 90);
                          ] );
                      ("times", `Int 1);
                    ];
                turned_away = None;
              };
          ]
        @ asked
            ~url:(`Assoc [ ("$fresh", `String "renewed") ])
            ~token:(`String "a.shorter.one") ~seconds:(`Int 90);
    }
