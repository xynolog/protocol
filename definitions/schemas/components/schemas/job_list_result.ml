open Xynolog_protocol_schema

let v =
  Author.component "JobListResult"
    (Author.schema ~description:"The reply to `job:list-requested`."
       ~type_:[ Object ]
       ~properties:
         [
           ("response", Author.schema ~ref_:(Author.ref Job_list_response.v) ());
         ]
       ~required:[ "response" ] ())
