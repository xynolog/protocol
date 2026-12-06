open Xynolog_protocol_schema

let v =
  Author.component "BrowseLinkClickedEvent"
    (Author.schema
       ~description:"Emitted when a link is clicked in the browse panel"
       ~type_:[ Object ]
       ~properties:
         [
           ("href", Author.schema ~type_:[ String ] ());
           ("label", Author.schema ~type_:[ String ] ());
         ]
       ~required:[ "href" ] ())
