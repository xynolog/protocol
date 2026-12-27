open Xynolog_protocol_schema

let v =
  Author.component "JobStatusResult"
    (Author.schema
       ~description:"The reply to `job:status-requested`: the job as it stands."
       ~type_:[ Object ]
       ~properties:[ ("response", Author.schema ~ref_:(Author.ref Job.v) ()) ]
       ~required:[ "response" ] ~additional_properties:(Boolean_schema false) ())
