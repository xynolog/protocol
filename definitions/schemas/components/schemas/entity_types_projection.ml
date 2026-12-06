open Xynolog_protocol_schema

let v =
  Author.component "EntityTypesProjection"
    (Author.schema
       ~description:
         "The knowledge base's entity-type vocabulary: the file \
          `projections/__system__/entitytypes.json` under the state directory, \
          the sum of the `frame:entity-type-added` events. Written as JSON \
          indented by two spaces."
       ~type_:[ Object ]
       ~properties:
         [
           ( "entityTypes",
             Author.schema
               ~description:"Every entity type added, each once, sorted."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               ~unique_items:true () );
         ]
       ~required:[ "entityTypes" ] ~additional_properties:(Boolean_schema false)
       ())
