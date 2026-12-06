open Xynolog_protocol_schema

let v =
  Author.component "BrowseExternalNavigateEvent"
    (Author.schema
       ~description:"Emitted when navigation to an external URL is requested"
       ~type_:[ Object ]
       ~properties:
         [
           ("url", Author.schema ~type_:[ String ] ());
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
         ]
       ~required:[ "url" ] ())
