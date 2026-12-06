open Xynolog_protocol_schema

let v =
  Author.component "JobClaimedResult"
    (Author.schema
       ~description:
         "The reply to a successful `job:claim`: the claimed job, now running \
          under the claimant."
       ~type_:[ Object ]
       ~properties:
         [ ("response", Author.schema ~ref_:(Author.ref Job_running.v) ()) ]
       ~required:[ "response" ] ~additional_properties:(Boolean_schema false) ())
