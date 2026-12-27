open Xynolog_protocol_schema

let v =
  Author.component "JobCreatedResult"
    (Author.schema
       ~description:
         "Result of a job:create, or of a job:ask: the queue has a job of this \
          id."
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~ref_:(Author.ref Job_created_result_response.v) ()
           );
         ]
       ~required:[ "response" ] ())
