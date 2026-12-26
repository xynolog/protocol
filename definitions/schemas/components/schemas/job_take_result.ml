open Xynolog_protocol_schema

let v =
  Author.component "JobTakeResult"
    (Author.schema ~description:"The reply to a `job:take`." ~type_:[ Object ]
       ~properties:
         [ ("response", Author.schema ~ref_:(Author.ref Job_take_reply.v) ()) ]
       ~required:[ "response" ] ~additional_properties:(Boolean_schema false) ())
