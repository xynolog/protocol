open Xynolog_protocol_schema

let v =
  Author.component "YieldedResource"
    (Author.schema ~description:"The resource a yield command wrote, by its id."
       ~type_:[ Object ]
       ~properties:
         [ ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ()) ]
       ~required:[ "resourceId" ] ())
