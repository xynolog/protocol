open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let var name = `Assoc [ ("$var", `String name) ]

(* The picture, the strokes it was drawn as, and the words written on it. *)
let picture = "dGhlIHBpY3R1cmU="
let strokes = "AAECA/79/P8="
let words = "TGFzIHBhbGFicmFz"

let drawing =
  [
    ("format", `String "application/vnd.apple.drawing");
    ("rel", `String "source");
    ("storageUri", `String "file://uploads/sketch.drawing");
  ]

let written =
  [
    ("format", `String "text/plain");
    ("rel", `String "other");
    ("storageUri", `String "file://uploads/sketch.txt");
    ("language", `String "es");
  ]

(* What the strokes were drawn with, which nothing says of the words. *)
let used = `List [ `Assoc [ ("name", `String "Apple Pencil") ] ]

let v =
  Author.case Places.Wire "content-upload-representations"
    {
      about =
        "an upload carries a resource's further files with it, each file's \
         bytes unchanged and in the order given, and what describes them, in \
         the same order, in representationFields";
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
          Driver
            {
              driver = "put";
              with_ =
                Some
                  [
                    ("name", `String "A sketch");
                    ("format", `String "image/png");
                    ("storageUri", `String "file://uploads/sketch.png");
                    ("bytes", `String picture);
                    ( "representations",
                      `List
                        [
                          `Assoc
                            (("bytes", `String strokes)
                            :: ("instrument", used) :: drawing);
                          `Assoc (("bytes", `String words) :: written);
                        ] );
                  ];
              returns = Some (`Assoc [ ("resourceId", var "uploaded") ]);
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
              answer = Some (`Assoc [ ("resourceId", var "uploaded") ]);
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
                    ("resource", var "uploaded");
                    ("bytes", `String picture);
                    ("representations", `List [ `String strokes; `String words ]);
                    ( "fields",
                      `Assoc
                        [
                          ("name", `String "A sketch");
                          ("format", `String "image/png");
                          ("storageUri", `String "file://uploads/sketch.png");
                          ( "representationFields",
                            `Assoc
                              [
                                ( "$json",
                                  `List
                                    [
                                      `Assoc
                                        (( "instrument",
                                           `Assoc [ ("$json", used) ] )
                                        :: drawing);
                                      `Assoc written;
                                    ] );
                              ] );
                        ] );
                  ];
              turned_away = None;
            };
        ];
    }
