open Xynolog_protocol_schema

let v =
  Author.component "BrowseKbRequest"
    (Author.schema
       ~description:"Request for the knowledge base's description of itself"
       ~type_:[ Object ] ~properties:[] ())
