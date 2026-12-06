open Xynolog_protocol_schema

let v =
  Author.component "OneOrMoreStrings"
    (Author.schema
       ~description:
         "One string, or a non-empty list of them: a JSON-LD term that may \
          take one value or several."
       ~one_of:
         [
           Author.schema ~type_:[ String ] ();
           Author.schema ~type_:[ Array ]
             ~items:(Author.schema ~type_:[ String ] ())
             ~min_items:1 ();
         ]
       ())
