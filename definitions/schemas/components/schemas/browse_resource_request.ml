open Xynolog_protocol_schema

let v =
  Author.component "BrowseResourceRequest"
    (Author.schema ~description:"Request to browse a single resource"
       ~type_:[ Object ]
       ~properties:
         [ ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ()) ]
       ~required:[ "resourceId" ] ())
