open Xynolog_protocol_schema

let v =
  Author.component "JobStatusResult"
    (Author.schema
       ~description:
         "The reply to `job:status-requested`: the job as the queue holds it, \
          but that a `yield` job's params are given without their `context`, \
          as an announcement gives them."
       ~type_:[ Object ]
       ~properties:[ ("response", Author.schema ~ref_:(Author.ref Job.v) ()) ]
       ~required:[ "response" ] ())
