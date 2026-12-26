open Xynolog_protocol_schema

let resource = "resource"

let v =
  Author.component "Yielded"
    (Author.schema
       ~description:
         "What a `yield` job yields. `resource`: a new resource, made from a \
          gathered context. `anchored-text`: the text of a resource that is \
          there, with the place of each word, which is added to it."
       ~type_:[ String ]
       ~enum:
         [ String_literal resource; String_literal Anchored_text_fields.role ]
       ())
