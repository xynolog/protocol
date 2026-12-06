open Xynolog_protocol_schema

let v =
  Author.component "JobStatusRequest"
    (Author.schema ~description:"Request to check the status of a job"
       ~type_:[ Object ]
       ~properties:[ ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ()) ]
       ~required:[ "jobId" ] ())
