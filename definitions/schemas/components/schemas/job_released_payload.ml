open Xynolog_protocol_schema

let v =
  Author.component "JobReleasedPayload"
    (Author.schema
       ~description:
         "Payload for job:released: its holder gave the job back. It waits \
          again, and no retry is spent."
       ~type_:[ Object ]
       ~properties:
         (Job_assigned_payload.of_the_job
         @ [
             Job_attempt.member "The attempt that is over.";
             Job_assigned_payload.holder "The DID of whoever gave the job back.";
           ])
       ~required:[ "jobId"; "jobType"; "attempt"; "holder" ]
       ~one_of:Job_yield.of_a_yield_job ())
