open Xynolog_protocol_schema

let v =
  Author.component "FailedJobSettleCommand"
    (Author.schema
       ~description:
         "Its holder says that they could not do a job. The dispatcher decides \
          whether it is tried again."
       ~type_:[ Object ]
       ~properties:
         (Job_attempt.settled "failed"
         @ [
             ("error", Author.schema ~ref_:(Author.ref Job_error.v) ());
             ( "failureClass",
               Author.schema ~ref_:(Author.ref Failure_class.v) () );
           ]
         @ Unit_cursor.checkpoint)
       ~required:(Job_attempt.required_of_settled @ [ "error" ])
       ~additional_properties:(Boolean_schema false) ())
