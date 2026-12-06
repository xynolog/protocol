open Xynolog_protocol_schema

let v =
  Author.component "BrowseRouterPushEvent"
    (Author.schema
       ~description:"Emitted when the browse panel requests a router navigation"
       ~type_:[ Object ]
       ~properties:
         [
           ("path", Author.schema ~type_:[ String ] ());
           ("reason", Author.schema ~type_:[ String ] ());
         ]
       ~required:[ "path" ] ())
