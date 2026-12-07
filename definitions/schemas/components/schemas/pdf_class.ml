open Xynolog_protocol_schema

let v =
  Author.component "PdfClass"
    (Author.schema
       ~description:
         "The class a PDF is sorted into, which decides how its text is read. \
          definitions/tables/smelter/extraction_cases.ml states what each \
          class is."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "A";
           String_literal "B";
           String_literal "C";
           String_literal "D";
           String_literal "E";
           String_literal "F";
           String_literal "G";
         ]
       ())
