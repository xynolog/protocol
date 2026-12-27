open Xynolog_protocol_schema

let v =
  Author.component "DerivedTextMediaType"
    (Author.schema
       ~description:
         "A media type whose text is derived: not its bytes decoded, but read \
          from them and added to the resource as an anchored text. Each type \
          whose `textSource` in definitions/tables/media_types/registry.ml is \
          `derived`, and no other."
       ~type_:[ String ]
       ~enum:[ String_literal "application/pdf" ]
       ())
