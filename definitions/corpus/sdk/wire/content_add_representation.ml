open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let var name = `Assoc [ ("$var", `String name) ]

(* The resource's picture, and the strokes it was drawn as. *)
let picture = "dGhlIHBpY3R1cmU="
let strokes = "AAECA/79/P8="

(* The strokes' SHA-256, and one that no file of the resource has. *)
let strokes_checksum =
  "19e95faba16b7003dff32e73267061023ba8ab9b97ade4e0c1664c063a5448ac"

let no_checksum_of_its =
  "459df713c4a7dd1616496a309516b3037ca1847007cf3c03483e2780d2f06c92"

let drawing =
  [
    ("format", `String "application/vnd.apple.drawing");
    ("rel", `String "source");
    ("storageUri", `String "file://uploads/sketch.drawing");
  ]

(* What it was drawn with. *)
let used =
  `List
    [
      `Assoc
        [
          ("name", `String "Freeform");
          ("version", `String "4.2");
          ("settings", `Assoc [ ("tool", `String "pencil") ]);
        ];
    ]

let added =
  `Assoc
    [
      ( "representation",
        `Assoc
          [
            ("mediaType", `String "application/vnd.apple.drawing");
            ("checksum", `String strokes_checksum);
            ("byteSize", `Int 8);
            ("rel", `String "source");
            ("storageUri", `String "file://uploads/sketch.drawing");
            ("instrument", used);
          ] );
    ]

let not_found = `Assoc [ ("code", `String "not-found"); ("status", `Int 404) ]

let read driver ?checksum outcome =
  let asked =
    match checksum with
    | Some checksum -> [ ("checksum", `String checksum) ]
    | None -> []
  in
  let returns, fails, status =
    match outcome with
    | Ok (media_type, bytes) ->
        ( Some
            (`Assoc
               [ ("contentType", `String media_type); ("bytes", `String bytes) ]),
          None,
          200 )
    | Error failure -> (None, Some failure, 404)
  in
  [
    Driver
      {
        driver;
        with_ = Some (("resource", var "r1") :: asked);
        returns;
        fails;
        as_ = None;
      };
    Wire
      {
        wire = "GET /resources/{id}";
        at = None;
        status = Some status;
        params = Some (`Assoc (("id", var "r1") :: asked));
        body = None;
        token = Some (var "token");
        headers = None;
        answer = None;
        as_ = None;
        follows = None;
        waited = None;
      };
  ]

let v =
  Author.case Places.Wire "content-add-representation"
    {
      about =
        "a file added to a resource is an upload to the resource's own path, \
         its bytes unchanged and its fields as given, and resolves with the \
         representation the gateway answers; a read given that \
         representation's checksum gives its bytes with its media type, whole \
         or as a stream, and one given none gives the display's; and a \
         checksum that no file of the resource has fails as not-found";
      source =
        "contract/TRANSPORT-CONTRACT.md § Content and the gateway's own \
         operations; definitions/gateway/paths/upload_representation.ml, \
         definitions/gateway/paths/get_resource_representation.ml";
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
          Driver
            {
              driver = "put-representation";
              with_ =
                Some
                  (("resource", var "r1")
                  :: ("bytes", `String strokes)
                  :: ("instrument", used) :: drawing);
              returns = Some added;
              fails = None;
              as_ = None;
            };
          Wire
            {
              wire = "POST /resources/{id}/representations";
              at = None;
              status = Some 202;
              params = Some (`Assoc [ ("id", var "r1") ]);
              body = None;
              token = Some (var "token");
              headers = None;
              answer = Some added;
              as_ = None;
              follows = None;
              waited = None;
            };
          Backend
            {
              backend = Added;
              with_ =
                Some
                  [
                    ("resource", var "r1");
                    ("bytes", `String strokes);
                    ( "fields",
                      `Assoc
                        (("instrument", `Assoc [ ("$json", used) ]) :: drawing)
                    );
                  ];
              turned_away = None;
            };
        ]
        @ read "get" ~checksum:strokes_checksum
            (Ok ("application/vnd.apple.drawing", strokes))
        @ read "get-stream" ~checksum:strokes_checksum
            (Ok ("application/vnd.apple.drawing", strokes))
        @ read "get" (Ok ("image/png", picture))
        @ read "get" ~checksum:no_checksum_of_its (Error not_found)
        @ [ Error { error = not_found } ]
        @ read "get-stream" ~checksum:no_checksum_of_its (Error not_found)
        @ [ Error { error = not_found } ];
    }
