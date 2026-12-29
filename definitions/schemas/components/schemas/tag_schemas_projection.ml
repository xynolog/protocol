open Xynolog_protocol_schema

let v =
  Author.component "TagSchemasProjection"
    (Author.schema
       ~description:
         "The knowledge base's tag schemas: `tagSchemas` of \
          definitions/tables/archivist/derived.ml, the sum of the \
          `frame:tag-schema-added` events. Written as JSON indented by two \
          spaces."
       ~type_:[ Object ]
       ~properties:
         [
           ( "tagSchemas",
             Author.schema
               ~description:
                 "Every tag schema added, sorted by `id`. A schema added again \
                  under an `id` replaces the one held."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Tag_schema.v) ())
               () );
         ]
       ~required:[ "tagSchemas" ] ~additional_properties:(Boolean_schema false)
       ())
