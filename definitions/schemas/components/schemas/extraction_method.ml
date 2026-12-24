open Xynolog_protocol_schema

let v =
  Author.component "ExtractionMethod"
    (Author.schema
       ~description:
         "How a text was read: a PDF's text layer (`pdf-text-layer`), a grid \
          written as rows (`table`), a filled form's values (`form`), pixels \
          by OCR (`ocr`), or by somebody who wrote it out or corrected it, a \
          person or a model (`transcribed`)."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "pdf-text-layer";
           String_literal "table";
           String_literal "form";
           String_literal "ocr";
           String_literal "transcribed";
         ]
       ())
