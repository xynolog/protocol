open Xynolog_protocol_schema

let v =
  Author.component "ReleasedJobSettleCommand"
    (Author.schema
       ~description:
         "Its holder lets go of a job. It waits for somebody again, and has \
          spent no retry. If a stop was asked for, it is cancelled."
       ~type_:[ Object ]
       ~properties:(Job_attempt.settled "released" @ Unit_cursor.checkpoint)
       ~required:Job_attempt.required_of_settled
       ~additional_properties:(Boolean_schema false) ())
