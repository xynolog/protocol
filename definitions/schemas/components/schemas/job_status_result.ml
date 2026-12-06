open Xynolog_protocol_schema

let v =
  Author.component "JobStatusResult"
    (Author.schema ~description:"Result of a job status request"
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~ref_:(Author.ref Job_status_response.v) () );
         ]
       ~required:[ "response" ] ())
