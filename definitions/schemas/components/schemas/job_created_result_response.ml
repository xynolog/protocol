open Xynolog_protocol_schema

let v =
  Author.component "JobCreatedResultResponse"
    (Author.schema ~type_:[ Object ]
       ~properties:[ ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ()) ]
       ~required:[ "jobId" ] ())
