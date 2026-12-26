open Xynolog_protocol_schema

let v =
  Author.component "JobProgressCompleteGenerated"
    (Author.schema
       ~description:
         "That a generation is written. Which resource it is, the job says \
          once it is complete. `truncated` is the same bit \
          `YieldJobDone.truncated` carries."
       ~type_:[ Object ]
       ~properties:
         [
           ( "code",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "complete-generated" ]
               () );
           ( "truncated",
             Author.schema
               ~description:
                 "True when the work stopped at its length limit: the resource \
                  is cut off, not complete."
               ~type_:[ Boolean ] () );
         ]
       ~required:[ "code"; "truncated" ] ())
