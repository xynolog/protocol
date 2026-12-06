open Xynolog_protocol_schema

let v =
  Author.component "EntityTypeAddedPayload"
    (Author.schema
       ~description:
         "Payload for frame:entity-type-added domain event (system-level, no \
          resourceId — fan-out is global)"
       ~type_:[ Object ]
       ~properties:[ ("entityType", Author.schema ~type_:[ String ] ()) ]
       ~required:[ "entityType" ] ())
