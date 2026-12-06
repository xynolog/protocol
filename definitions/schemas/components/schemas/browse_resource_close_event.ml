open Xynolog_protocol_schema

let v =
  Author.component "BrowseResourceCloseEvent"
    (Author.schema
       ~description:"Emitted when a resource is closed in the browse panel"
       ~type_:[ Object ]
       ~properties:
         [ ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ()) ]
       ~required:[ "resourceId" ] ())
