open Xynolog_protocol_schema

let v =
  Author.component "JobSettleResult"
    (Author.schema ~description:"The reply to a `job:settle`." ~type_:[ Object ]
       ~properties:
         [ ("response", Author.schema ~ref_:(Author.ref Job_reply.v) ()) ]
       ~required:[ "response" ] ~additional_properties:(Boolean_schema false) ())
