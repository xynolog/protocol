open Xynolog_protocol_schema

let v =
  Author.component "YieldCloneTokenRequest"
    (Author.schema
       ~description:"Bus command to request a clone token for a resource."
       ~type_:[ Object ]
       ~properties:
         [ ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ()) ]
       ~required:[ "resourceId" ] ())
