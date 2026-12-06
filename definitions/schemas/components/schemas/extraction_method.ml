open Xynolog_protocol_schema

let v =
  Author.component "ExtractionMethod"
    (Author.schema
       ~description:
         "How a text was extracted: a plain text taken as it is, a PDF's text \
          layer read, a grid written as rows, a filled form's values read, or \
          pixels read by OCR."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "text-passthrough";
           String_literal "pdf-text-layer";
           String_literal "table";
           String_literal "form";
           String_literal "ocr";
         ]
       ())
