open Xynolog_protocol_schema

let v =
  Author.component "JobCancelResult"
    (Author.schema
       ~description:
         "What a cancel did, in the `response` of `job:cancel-ok`: whether the \
          queue acted on the job it named. A pending job is cancelled \
          outright; a running one is left to its worker, so for it true means \
          accepted, not stopped."
       ~type_:[ Object ]
       ~properties:
         [
           ( "cancelled",
             Author.schema
               ~description:
                 "True when the queue acted on the job; false when the job is \
                  unknown, is over, or left the state it was found in before \
                  the queue could act."
               ~type_:[ Boolean ] () );
         ]
       ~required:[ "cancelled" ] ())
