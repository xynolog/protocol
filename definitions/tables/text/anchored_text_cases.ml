open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Text_anchored_text_cases

(* Checksums, each told from the others by its digit. *)
let of_digit digit = String.make 64 digit
let content = of_digit 'c'
let earlier_content = of_digit 'e'
let text = of_digit 'a'

let representation rel media_type checksum more =
  `Assoc
    ([
       ("mediaType", `String media_type);
       ("rel", `String rel);
       ("checksum", `String checksum);
     ]
    @ more)

let display media_type = representation "display" media_type content []

let anchored_text =
  representation "anchored-text"
    Definitions_schemas.Page_anchored_text.media_type text

let read_from content = anchored_text [ ("contentChecksum", `String content) ]

let resource representations =
  `Assoc
    [
      ("@context", `String "https://schema.org");
      ("@id", `String "res-1");
      ("name", `String "A resource");
      ("representations", `List representations);
    ]

let pdf = "application/pdf"

(* A PDF that is the display, and whose checksum is not stated. *)
let unsaid = `Assoc [ ("mediaType", `String pdf); ("rel", `String "display") ]

let v =
  Author.table "text" "anchored-text-cases" ~stamp
    {
      comment =
        "Which of a resource's files is its anchored text, resource by \
         resource, for whoever has to know it from the resource's descriptor, \
         without reading the text: the Smelter, to index a text again only \
         where it is another one; the Worker, to add one only where it is \
         still wanted; and a viewer, to read again only what it does not hold. \
         Whoever else reads the text asks for it by its media type, and \
         decides nothing (contract/TRANSPORT-HTTP.md § Which representation is \
         answered); the Smelter reads the one it found here, by its checksum. \
         An anchored text is a representation whose `rel` is `anchored-text`, \
         and a resource shows at most one, its present content's. THE RULE. \
         The resource's display, the representation whose `rel` is `display`, \
         says whether there is one to have: its media type's `textSource`, in \
         definitions/tables/media_types/registry.ml, is `derived`, or the \
         answer is `no-map`. A resource with no display has no media type, and \
         is `no-map` too. Whether the display has stored bytes is not looked \
         at: of one that has none, a read of the text answers `no-map` \
         (contract/W3C-SELECTORS.md A2), and this `not-yet`, since a text can \
         be added once it has some. The anchored text is `taken`, by its own \
         `checksum`, where its `contentChecksum` is the display's `checksum`. \
         Where either is not stated, they are not the same. One that was read \
         from other bytes is passed over, and the answer is `not-yet`, as \
         where there is none. The Archivist shows no such text (ARCHIVIST.md § \
         How each event changes the views), and the two are compared all the \
         same: that text's words would be put where they are not. Where a \
         representation is in the list says nothing. What the bytes are is \
         definitions/tables/text/unpack_cases.ml's to say.";
      cases =
        [
          Taken
            {
              why = "a text read from the display's bytes is taken";
              resource = resource [ display pdf; read_from content ];
              taken = text;
            };
          Taken
            {
              why = "wherever it is in the list";
              resource =
                resource
                  [
                    read_from content;
                    representation "source" "text/markdown" earlier_content [];
                    display pdf;
                  ];
              taken = text;
            };
          Taken
            {
              why =
                "a media type is told without its parameters and whatever its \
                 case";
              resource =
                resource
                  [ display "Application/PDF; version=1.7"; read_from content ];
              taken = text;
            };
          Absent
            {
              why = "a PDF that nobody has added a text to has none yet";
              resource = resource [ display pdf ];
              absent = Not_yet;
            };
          Absent
            {
              why =
                "nor has one that is shown with a text of other content, which \
                 is passed over";
              resource = resource [ display pdf; read_from earlier_content ];
              absent = Not_yet;
            };
          Absent
            {
              why = "nor one that does not say what it was read from";
              resource = resource [ display pdf; anchored_text [] ];
              absent = Not_yet;
            };
          Absent
            {
              why = "of a display with no checksum, no text is known to be its";
              resource = resource [ unsaid; read_from content ];
              absent = Not_yet;
            };
          Absent
            {
              why = "though neither of the two states one";
              resource = resource [ unsaid; anchored_text [] ];
              absent = Not_yet;
            };
          Absent
            {
              why = "another of its files is no anchored text";
              resource =
                resource
                  [
                    display pdf;
                    representation "other" "application/json" text
                      [ ("contentChecksum", `String content) ];
                  ];
              absent = Not_yet;
            };
          Absent
            {
              why = "a text file's bytes are its text, and it has no other";
              resource = resource [ display "text/markdown" ];
              absent = No_map;
            };
          Absent
            {
              why =
                "it is the display that says so, and not that a PDF is among \
                 its files";
              resource =
                resource
                  [
                    display "text/markdown";
                    representation "other" pdf earlier_content [];
                  ];
              absent = No_map;
            };
          Absent
            {
              why = "nothing reads the text of a picture";
              resource = resource [ display "image/png" ];
              absent = No_map;
            };
          Absent
            {
              why = "nor of a type the registry does not list";
              resource = resource [ display "application/x-unheard-of" ];
              absent = No_map;
            };
          Absent
            {
              why = "a resource with no display has no text to have";
              resource = resource [ read_from content ];
              absent = No_map;
            };
        ];
    }
