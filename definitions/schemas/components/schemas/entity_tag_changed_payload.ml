open Xynolog_protocol_schema

let v =
  Author.component "EntityTagChangedPayload"
    (Author.schema
       ~description:
         "Payload for mark:entity-tag-added and mark:entity-tag-removed domain \
          events"
       ~type_:[ Object ]
       ~properties:[ ("entityType", Author.schema ~type_:[ String ] ()) ]
       ~required:[ "entityType" ] ())
