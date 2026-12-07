open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "AnchorMethod"
    (Author.schema ~title:"AnchorMethod"
       ~description:
         "How a quoted selection was found in a text. Which word a span is \
          found by is reconcile's rule \
          (definitions/tables/annotations/reconcile_cases.ml)."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "unique-match";
           String_literal "context-recovered";
           String_literal "first-of-many";
           String_literal "fuzzy-match";
         ]
       ())
