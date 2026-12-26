open Xynolog_protocol_schema

let v =
  Author.component "CompletedJobSettleCommand"
    (Author.schema ~description:"Its holder says that a job is done."
       ~type_:[ Object ]
       ~properties:
         (Job_attempt.settled "completed"
         @ [
             ( "result",
               Author.schema ~ref_:(Author.ref Job_result.v)
                 ~description:
                   "What the holder has to say of the work. A program states \
                    it, and a person need not. One of another kind of job than \
                    this one is refused. What was made is no part of it: the \
                    record says that."
                 () );
           ])
       ~required:Job_attempt.required_of_settled
       ~additional_properties:(Boolean_schema false) ())
