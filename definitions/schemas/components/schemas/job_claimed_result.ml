open Xynolog_protocol_schema

let v =
  Author.component "JobClaimedResult"
    (Author.schema
       ~description:"The reply to a `job:claim` that was given a job."
       ~type_:[ Object ]
       ~properties:
         [ ("response", Author.schema ~ref_:(Author.ref Job_claim_reply.v) ()) ]
       ~required:[ "response" ] ~additional_properties:(Boolean_schema false) ())
