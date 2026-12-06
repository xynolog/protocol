open Xynolog_protocol_schema

let v =
  Author.component "OneOrMoreUris"
    (Author.schema
       ~description:
         "One URI, or a non-empty list of them: a JSON-LD term that may name \
          one resource or several."
       ~one_of:
         [
           Author.schema ~type_:[ String ] ~format:Uri ();
           Author.schema ~type_:[ Array ]
             ~items:(Author.schema ~type_:[ String ] ~format:Uri ())
             ~min_items:1 ();
         ]
       ())
