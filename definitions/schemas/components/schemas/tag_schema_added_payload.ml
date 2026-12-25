open Xynolog_protocol_schema

let v =
  Author.component "TagSchemaAddedPayload"
    (Author.schema
       ~description:
         "Payload for frame:tag-schema-added domain event, in the vocabulary's \
          stream: no resourceId, and its fan-out is global to the KB."
       ~type_:[ Object ]
       ~properties:
         [ ("schema", Author.schema ~ref_:(Author.ref Tag_schema.v) ()) ]
       ~required:[ "schema" ] ())
