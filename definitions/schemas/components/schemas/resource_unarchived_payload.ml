open Xynolog_protocol_schema

let v =
  Author.component "ResourceUnarchivedPayload"
    (Author.schema
       ~description:"Payload for mark:unarchived domain event (empty payload)"
       ~type_:[ Object ] ())
