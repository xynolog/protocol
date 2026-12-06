open Xynolog_protocol_schema

let v =
  Author.component "JobCreatedResult"
    (Author.schema ~description:"Result of a job:create command"
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~ref_:(Author.ref Job_created_result_response.v) ()
           );
         ]
       ~required:[ "response" ] ())
