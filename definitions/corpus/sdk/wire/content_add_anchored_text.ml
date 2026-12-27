open Xynolog_protocol_schema
open Xynolog_protocol.Corpus.Case

let var name = `Assoc [ ("$var", `String name) ]

(* The paper, and the SHA-256 of it and of another. *)
let paper = "dGhlIHBhcGVy"

let paper_checksum =
  "9a51458454822acedb1b4876223373f5bd269e682b9d8353baa68aba3363535f"

let other_checksum =
  "41d0ecca7e2594f9836c4c765222fccc6d55f0fd767f386db6c7b2f0044cc098"

(* {"text":"Ada Byron","lines":[{"p":1,"y":700,"h":12,
   "words":[[72,18,0,3],[93,34,4,9]]}],"method":"transcribed"} *)
let text =
  "eyJ0ZXh0IjoiQWRhIEJ5cm9uIiwibGluZXMiOlt7InAiOjEsInkiOjcwMCwiaCI6MTIsIndvcmRzIjpbWzcyLDE4LDAsM10sWzkzLDM0LDQsOV1dfV0sIm1ldGhvZCI6InRyYW5zY3JpYmVkIn0="

let text_checksum =
  "020302d5afec977a44bbaef0d1db25df2b7355d91d76ec6ade9dfe37f88b1550"

(* What it was written out with. *)
let used = `List [ `Assoc [ ("name", `String "a pencil") ] ]

let added =
  `Assoc
    [
      ( "representation",
        `Assoc
          [
            ( "mediaType",
              `String Definitions_schemas.Page_anchored_text.media_type );
            ("checksum", `String text_checksum);
            ("byteSize", `Int 114);
            ("rel", `String Definitions_schemas.Anchored_text_fields.role);
            ("storageUri", var "_");
            ("language", `String "en");
            ("instrument", used);
            ("contentChecksum", `String paper_checksum);
            ("conformsTo", var "_");
          ] );
    ]

let refused = `Assoc [ ("code", `String "conflict"); ("status", `Int 409) ]

let put with_ ~returns ~fails status =
  [
    Driver
      {
        driver = "put-anchored-text";
        with_ = Some (("resource", var "r1") :: ("bytes", `String text) :: with_);
        returns;
        fails;
        as_ = None;
      };
    Wire
      {
        wire = "POST /resources/{id}/representations";
        at = None;
        status = Some status;
        params = Some (`Assoc [ ("id", var "r1") ]);
        body = None;
        token = Some (var "token");
        headers = None;
        answer = returns;
        as_ = None;
        follows = None;
        waited = None;
      };
  ]

let v =
  Author.case Places.Wire "content-add-anchored-text"
    {
      about =
        "a resource's anchored text is added by an upload to the resource's \
         own path, its bytes unchanged, its format and its role as every one's \
         are and the rest as given, the job it is added for among them, and \
         resolves with the representation the gateway answers; and one that is \
         in place of another than the resource has fails as conflict";
      source =
        "contract/TRANSPORT-CONTRACT.md § Content and the gateway's own \
         operations; definitions/gateway/paths/upload_representation.ml; \
         definitions/schemas/components/schemas/anchored_text_fields.ml";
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
                    ("mediaType", `String "application/pdf");
                    ("bytes", `String paper);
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
        @ put
            [
              ("contentChecksum", `String paper_checksum);
              ("jobId", `String "job-1");
              ("attempt", `Int 2);
              ("language", `String "en");
              ("instrument", used);
            ]
            ~returns:(Some added) ~fails:None 202
        @ [
            Backend
              {
                backend = Added;
                with_ =
                  Some
                    [
                      ("resource", var "r1");
                      ("bytes", `String text);
                      ( "fields",
                        `Assoc
                          [
                            ( "format",
                              `String
                                Definitions_schemas.Page_anchored_text
                                .media_type );
                            ( "rel",
                              `String
                                Definitions_schemas.Anchored_text_fields.role );
                            ("contentChecksum", `String paper_checksum);
                            ("jobId", `String "job-1");
                            ("attempt", `String "2");
                            ("language", `String "en");
                            ("instrument", `Assoc [ ("$json", used) ]);
                          ] );
                    ];
                turned_away = None;
              };
          ]
        @ put
            [
              ("contentChecksum", `String paper_checksum);
              ("replaces", `String other_checksum);
            ]
            ~returns:None ~fails:(Some refused) 409
        @ [ Error { error = refused }; Quiet { quiet = 300 } ];
    }
