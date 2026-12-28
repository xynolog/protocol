open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let var name = `Assoc [ ("$var", `String name) ]

(* Files, by their bytes. *)

let paper = "dGhlIHBhcGVy"

(* {"text":"Ada Lovelace","lines":[{"p":1,"y":700,"h":12,
   "words":[[72,18,0,3],[93,49,4,12]]}],"method":"pdf-text-layer",
   "pdfClass":"A"} *)
let first =
  "eyJ0ZXh0IjoiQWRhIExvdmVsYWNlIiwibGluZXMiOlt7InAiOjEsInkiOjcwMCwiaCI6MTIsIndvcmRzIjpbWzcyLDE4LDAsM10sWzkzLDQ5LDQsMTJdXX1dLCJtZXRob2QiOiJwZGYtdGV4dC1sYXllciIsInBkZkNsYXNzIjoiQSJ9"

(* {"text":"Ada Byron","lines":[{"p":1,"y":700,"h":12,
   "words":[[72,18,0,3],[93,34,4,9]]}],"method":"transcribed"} *)
let newer =
  "eyJ0ZXh0IjoiQWRhIEJ5cm9uIiwibGluZXMiOlt7InAiOjEsInkiOjcwMCwiaCI6MTIsIndvcmRzIjpbWzcyLDE4LDAsM10sWzkzLDM0LDQsOV1dfV0sIm1ldGhvZCI6InRyYW5zY3JpYmVkIn0="

(* {"declined":"encrypted"} *)
let decline = "eyJkZWNsaW5lZCI6ImVuY3J5cHRlZCJ9"

(* {"text":"Ada Lovelace"}, which says neither where its words are nor how it
   was read. *)
let no_text = "eyJ0ZXh0IjoiQWRhIExvdmVsYWNlIn0="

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

(* ── The reads ─────────────────────────────────────────────────────── *)

(* The Archivist holds these bytes, of [media_type], as the display of
   [resource]. *)
let display resource media_type bytes =
  Backend
    {
      backend = Content;
      with_ =
        Some
          [
            ("resource", var resource);
            ("mediaType", `String media_type);
            ("bytes", `String bytes);
          ];
      turned_away = None;
    }

(* It holds a file beside that of the paper. *)
let beside rel media_type bytes more =
  Backend
    {
      backend = Representation;
      with_ =
        Some
          ([
             ("resource", var "r1");
             ("mediaType", `String media_type);
             ("rel", `String rel);
             ("bytes", `String bytes);
           ]
          @ more);
      turned_away = None;
    }

(* What a read that asked for plain JSON as well would be given: it comes
   before a text. *)
let source = beside "source" "application/json" "e30=" []

(* A text of the paper: the [first], or what has been [written] over it since. *)
let text ?written () =
  beside Definitions_schemas.Anchored_text_fields.role
    Definitions_schemas.Page_anchored_text.media_type first
    (match written with
    | Some written -> [ ("written", `String written) ]
    | None -> [])

(* A read of the anchored text of [resource], called [name]: the one request it
   makes, or each of the [sent] ones, which names no checksum and is answered
   with this [status], and what the read comes to. *)
let read ?(sent = 1) name resource status outcome =
  let returns, fails =
    match outcome with
    | Ok answer -> (Some (`Assoc [ ("value", answer) ]), None)
    | Error failure -> (None, Some (`Assoc failure))
  in
  [
    Driver
      {
        driver = "anchoredText";
        with_ = Some [ ("resource", var resource) ];
        returns = None;
        fails = None;
        as_ = Some name;
      };
  ]
  @ List.init sent (fun _ ->
      Http_fetch
        {
          fetch = "GET /resources/{id}";
          params = Some (`Assoc [ ("id", var resource) ]);
          status;
        })
  @ [ Settles { settles = name; returns; fails; abandoned = None } ]

let not_found = [ ("code", `String "not-found"); ("status", `Int 404) ]
let error = [ ("code", `String "error") ]
let unavailable = [ ("code", `String "unavailable"); ("status", `Int 500) ]

let v =
  Author.case Places.Live "anchored-text-read"
    {
      about =
        "a resource's anchored text is read by its media type and no other, in \
         one request, and unpacked; where there is none, the answer says why; \
         a resource that is not there fails as not-found; bytes that are no \
         anchored text fail, and are not read again; and a text that could not \
         be read fails, and is never said to be none";
      source =
        "contract/W3C-SELECTORS.md § The anchored text of a resource; \
         contract/TRANSPORT-HTTP.md § Which representation is answered; \
         definitions/tables/text/unpack_cases.ml";
      planes = None;
      tier = Some Fleet;
      telemetry = None;
      steps =
        [
          display "r1" "application/pdf" paper;
          source;
          display "r2" "image/png" paper;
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
        @ read "none" "r1" (Some 406) (Ok (kind "not-yet"))
        @ read "ofAPicture" "r2" (Some 406) (Ok (kind "no-map"))
        @ read "ofNoResource" "r3" (Some 404) (Error not_found)
        @ [
            Error { error = `Assoc not_found };
            Backend
              {
                backend = Description;
                with_ =
                  Some
                    [
                      ("resource", var "r3");
                      ( "graph",
                        `Assoc
                          [
                            ( "resource",
                              `Assoc
                                [
                                  ("@context", `String "https://schema.org/");
                                  ("@id", var "r3");
                                  ("name", `String "A name and no file");
                                  ("representations", `List []);
                                ] );
                            ("annotations", `List []);
                          ] );
                    ];
                turned_away = None;
              };
          ]
        @ read "ofNoDisplay" "r3" (Some 404) (Ok (kind "no-map"))
        @ [ text () ]
        @ read "text" "r1" None (Ok first_read)
        (* A newer text of the same content is written over the first before the
           record says so. It is a text of that content all the same. *)
        @ [ text ~written:newer () ]
        @ read "writtenOver" "r1" None (Ok newer_read)
        @ [ text ~written:decline () ]
        @ read "declined" "r1" None
            (Ok
               (`Assoc
                  [
                    ("kind", `String "declined");
                    ("declined", `String "encrypted");
                  ]))
        @ [ text ~written:no_text () ]
        @ read "noText" "r1" None (Error error)
        @ [
            Error { error = `Assoc error };
            Backend
              {
                backend = Refuse;
                with_ =
                  Some
                    [
                      ("wire", `String "GET /resources/{id}");
                      ("status", `Int 500);
                      ( "body",
                        `Assoc
                          [
                            ( "error",
                              `String "The text's file could not be read" );
                          ] );
                      ("times", `Int 2);
                    ];
                turned_away = None;
              };
          ]
        (* As any read is, it is asked for a second time first. *)
        @ read ~sent:2 "unread" "r1" (Some 500) (Error unavailable)
        @ [ Error { error = `Assoc unavailable }; Quiet { quiet = 300 } ];
    }
