open Xynolog_protocol_schema

let v =
  Author.component "BrowseEntityTypeClickedEvent"
    (Author.schema
       ~description:"Emitted when an entity type is clicked in the browse panel"
       ~type_:[ Object ]
       ~properties:[ ("entityType", Author.schema ~type_:[ String ] ()) ]
       ~required:[ "entityType" ] ())
