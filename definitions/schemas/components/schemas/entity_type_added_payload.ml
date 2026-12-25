open Xynolog_protocol_schema

let v =
  Author.component "EntityTypeAddedPayload"
    (Author.schema
       ~description:
         "Payload for frame:entity-type-added domain event, in the \
          vocabulary's stream: no resourceId, and its fan-out is global to the \
          KB."
       ~type_:[ Object ]
       ~properties:[ ("entityType", Author.schema ~type_:[ String ] ()) ]
       ~required:[ "entityType" ] ())
