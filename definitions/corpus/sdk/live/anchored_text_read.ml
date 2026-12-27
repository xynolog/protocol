open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let var name = `Assoc [ ("$var", `String name) ]

(* A file by its bytes, and their SHA-256. *)
type file = { bytes : string; checksum : string }

(* The paper, and what it was before it was given new content. *)
let paper =
  {
    bytes = "dGhlIHBhcGVy";
    checksum =
      "9a51458454822acedb1b4876223373f5bd269e682b9d8353baa68aba3363535f";
  }

let earlier_checksum =
  "41d0ecca7e2594f9836c4c765222fccc6d55f0fd767f386db6c7b2f0044cc098"

(* {"text":"Ada Lovelace","lines":[{"p":1,"y":700,"h":12,
   "words":[[72,18,0,3],[93,49,4,12]]}],"method":"pdf-text-layer",
   "pdfClass":"A"} *)
let first =
  {
    bytes =
      "eyJ0ZXh0IjoiQWRhIExvdmVsYWNlIiwibGluZXMiOlt7InAiOjEsInkiOjcwMCwiaCI6MTIsIndvcmRzIjpbWzcyLDE4LDAsM10sWzkzLDQ5LDQsMTJdXX1dLCJtZXRob2QiOiJwZGYtdGV4dC1sYXllciIsInBkZkNsYXNzIjoiQSJ9";
    checksum =
      "ef0eabd592fe4a3676ebd63688b9c7fc0ed61bc64cb839126318d39b448f4404";
  }

(* {"text":"Ada Byron","lines":[{"p":1,"y":700,"h":12,
   "words":[[72,18,0,3],[93,34,4,9]]}],"method":"transcribed"} *)
let newer =
  {
    bytes =
      "eyJ0ZXh0IjoiQWRhIEJ5cm9uIiwibGluZXMiOlt7InAiOjEsInkiOjcwMCwiaCI6MTIsIndvcmRzIjpbWzcyLDE4LDAsM10sWzkzLDM0LDQsOV1dfV0sIm1ldGhvZCI6InRyYW5zY3JpYmVkIn0=";
    checksum =
      "020302d5afec977a44bbaef0d1db25df2b7355d91d76ec6ade9dfe37f88b1550";
  }

(* {"declined":"encrypted"} *)
let decline =
  {
    bytes = "eyJkZWNsaW5lZCI6ImVuY3J5cHRlZCJ9";
    checksum =
      "f23035a8025569def62ad2c5b8529a0165eef919a410aa543a85a26ed5e87b61";
  }

(* {"text":"Ada Lovelace"}, which says neither where its words are nor how it
   was read. *)
let no_text =
  {
    bytes = "eyJ0ZXh0IjoiQWRhIExvdmVsYWNlIn0=";
    checksum =
      "271dc0d02fc753214c629052e48e76fa94a9ee015d0f1320005bd44196605441";
  }

(* Two checksums that no file of the resource has. *)
let gone = "459df713c4a7dd1616496a309516b3037ca1847007cf3c03483e2780d2f06c92"

let gone_too =
  "19e95faba16b7003dff32e73267061023ba8ab9b97ade4e0c1664c063a5448ac"

let word start end_ x width =
  `Assoc
    [
      ("start", `Int start);
      ("end", `Int end_);
      ("page", `Int 1);
      ("x", `Int x);
      ("y", `Int 700);
      ("width", `Int width);
      ("height", `Int 12);
    ]

let first_read =
  `Assoc
    [
      ("kind", `String "extracted");
      ("text", `String "Ada Lovelace");
      ("items", `List [ word 0 3 72 18; word 4 12 93 49 ]);
      ("method", `String "pdf-text-layer");
      ("pdfClass", `String "A");
    ]

let newer_read =
  `Assoc
    [
      ("kind", `String "extracted");
      ("text", `String "Ada Byron");
      ("items", `List [ word 0 3 72 18; word 4 9 93 34 ]);
      ("method", `String "transcribed");
    ]

let kind kind = `Assoc [ ("kind", `String kind) ]

(* ── What the record says of the resource ───────────────────────────── *)

let display media_type =
  `Assoc
    [
      ("mediaType", `String media_type);
      ("rel", `String "display");
      ("checksum", `String paper.checksum);
    ]

let anchored_text ?(read_from = paper.checksum) checksum =
  `Assoc
    [
      ("mediaType", `String Definitions_schemas.Page_anchored_text.media_type);
      ("rel", `String Definitions_schemas.Anchored_text_fields.role);
      ("checksum", `String checksum);
      ("contentChecksum", `String read_from);
    ]

let pdf = display "application/pdf"

(* The client asks the record for the description, as the request [as_], and
   is told these representations. *)
let described as_ representations =
  [
    Bus_fetch
      {
        fetch = "browse:resource-requested";
        payload = Some (`Assoc [ ("resourceId", var "r1") ]);
        as_;
      };
    Backend
      {
        backend = Emit;
        with_ =
          Some
            [
              ("channel", `String "browse:resource-result");
              ("correlationId", var as_);
              ( "payload",
                `Assoc
                  [
                    ( "response",
                      `Assoc
                        [
                          ( "resource",
                            `Assoc
                              [
                                ("@context", `String "https://schema.org/");
                                ("@id", var "r1");
                                ("name", `String "A paper");
                                ("representations", `List representations);
                              ] );
                          ("lastSequence", `Int 1);
                        ] );
                  ] );
            ];
        turned_away = None;
      };
  ]

(* The client then reads the resource's bytes, by this checksum. *)
let bytes_read ?status checksum =
  [
    Http_fetch
      {
        fetch = "GET /resources/{id}";
        params =
          Some (`Assoc [ ("id", var "r1"); ("checksum", `String checksum) ]);
        status;
      };
  ]

(* A read of the resource's anchored text, called [name]: all it asks for, in
   order, and what it comes to. *)
let read name asked outcome =
  Driver
    {
      driver = "anchoredText";
      with_ = Some [ ("resource", var "r1") ];
      returns = None;
      fails = None;
      as_ = Some name;
    }
  :: List.concat asked
  @ [
      (let returns, fails =
         match outcome with
         | Ok answer -> (Some (`Assoc [ ("value", answer) ]), None)
         | Error failure -> (None, Some (`Assoc failure))
       in
       Settles { settles = name; returns; fails; abandoned = None });
    ]

(* The Archivist holds this file of the resource's, beside its display.
   [written] is what was written over it since, where something was. *)
let held ?written file =
  Backend
    {
      backend = Representation;
      with_ =
        Some
          ([
             ("resource", var "r1");
             ( "mediaType",
               `String Definitions_schemas.Page_anchored_text.media_type );
             ("rel", `String Definitions_schemas.Anchored_text_fields.role);
             ("bytes", `String file.bytes);
           ]
          @
          match written with
          | Some written -> [ ("written", `String written.bytes) ]
          | None -> []);
      turned_away = None;
    }

let not_found = [ ("code", `String "not-found"); ("status", `Int 404) ]
let error = [ ("code", `String "error") ]

(* The client reads by a checksum that no file of the resource has, and says
   so on its error stream. *)
let not_there checksum =
  bytes_read ~status:404 checksum @ [ Error { error = `Assoc not_found } ]

let v =
  Author.case Places.Live "anchored-text-read"
    {
      about =
        "a resource's anchored text is the one its description names as read \
         from the display's bytes, read by its checksum and unpacked; where it \
         names none, the answer says why and no bytes are read; one whose file \
         is gone, or has become another's, is looked for again from the \
         description, once; and bytes that are no anchored text fail";
      source =
        "contract/W3C-SELECTORS.md § The anchored text of a resource; \
         definitions/tables/text/anchored_text_cases.ml, \
         definitions/tables/text/unpack_cases.ml";
      planes = None;
      tier = Some Fleet;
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
                    ("mediaType", `String "application/pdf");
                    ("bytes", `String paper.bytes);
                  ];
              turned_away = None;
            };
          held first;
          held decline;
          held no_text;
          Backend
            {
              backend = Listen;
              with_ =
                Some
                  [
                    ("channels", `List [ `String "browse:resource-requested" ]);
                  ];
              turned_away = None;
            };
          Driver
            {
              driver = "open";
              with_ =
                Some
                  [
                    ( "timing",
                      `Assoc
                        [
                          ("busRequestTimeoutMs", `Int 5000);
                          ("reconnectMs", `Int 50);
                          ("lazyRemoveMs", `Int 50);
                          ("lingerMs", `Int 50);
                        ] );
                  ];
              returns = None;
              fails = None;
              as_ = None;
            };
          State { state = Open };
        ]
        @ read "text"
            [
              described "d1" [ pdf; anchored_text first.checksum ];
              bytes_read first.checksum;
            ]
            (Ok first_read)
        @ read "declined"
            [
              described "d2" [ pdf; anchored_text decline.checksum ];
              bytes_read decline.checksum;
            ]
            (Ok
               (`Assoc
                  [
                    ("kind", `String "declined");
                    ("declined", `String "encrypted");
                  ]))
        @ read "none" [ described "d3" [ pdf ] ] (Ok (kind "not-yet"))
        (* The Archivist describes no resource so. A reader compares the two
           checksums all the same. *)
        @ read "ofOtherContent"
            [
              described "d4"
                [
                  pdf; anchored_text ~read_from:earlier_checksum first.checksum;
                ];
            ]
            (Ok (kind "not-yet"))
        @ read "ofAPicture"
            [ described "d5" [ display "image/png" ] ]
            (Ok (kind "no-map"))
        @ read "gone"
            [
              described "d6" [ pdf; anchored_text gone ];
              not_there gone;
              described "d7" [ pdf; anchored_text first.checksum ];
              bytes_read first.checksum;
            ]
            (Ok first_read)
        @ read "goneTwice"
            [
              described "d8" [ pdf; anchored_text gone ];
              not_there gone;
              described "d9" [ pdf; anchored_text gone_too ];
              not_there gone_too;
            ]
            (Error not_found)
        @ read "noText"
            [
              described "d10" [ pdf; anchored_text no_text.checksum ];
              bytes_read no_text.checksum;
            ]
            (Error error)
        (* The newer one is written over the first, and then recorded. *)
        @ [ held ~written:newer first; held newer ]
        @ read "writtenOver"
            [
              described "d11" [ pdf; anchored_text first.checksum ];
              bytes_read first.checksum;
              described "d12" [ pdf; anchored_text newer.checksum ];
              bytes_read newer.checksum;
            ]
            (Ok newer_read)
        @ read "writtenOverTwice"
            [
              described "d13" [ pdf; anchored_text first.checksum ];
              bytes_read first.checksum;
              described "d14" [ pdf; anchored_text first.checksum ];
              bytes_read first.checksum;
            ]
            (Error error)
        @ [ Quiet { quiet = 300 } ];
    }
