open Xynolog_protocol_schema

let v =
  Author.component "JobCreatedResult"
    (Author.schema
       ~description:
         "The reply to a `job:create`, or to a `job:ask`: the job, which the \
          queue has."
       ~type_:[ Object ]
       ~properties:[ ("response", Author.schema ~ref_:(Author.ref Job.v) ()) ]
       ~required:[ "response" ] ~additional_properties:(Boolean_schema false) ())
