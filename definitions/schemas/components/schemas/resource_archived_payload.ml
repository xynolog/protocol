open Xynolog_protocol_schema

let v =
  Author.component "ResourceArchivedPayload"
    (Author.schema ~description:"Payload for mark:archived domain event"
       ~type_:[ Object ]
       ~properties:[ ("reason", Author.schema ~type_:[ String ] ()) ]
       ())
