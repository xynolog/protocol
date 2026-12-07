open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "MatchQuality"
    (Author.schema ~title:"MatchQuality"
       ~description:
         "Which looser search found a quoted selection, stated of a span whose \
          `anchorMethod` is `fuzzy-match` and only then. Which search finds it \
          is reconcile's rule \
          (definitions/tables/annotations/reconcile_cases.ml)."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "normalized";
           String_literal "case-insensitive";
           String_literal "fuzzy";
         ]
       ())
