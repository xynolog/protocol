open Xynolog_protocol_schema

let v =
  Author.component "JobCompletedPayload"
    (Author.schema
       ~description:
         "Payload for job:completed: its holder said that the job is done."
       ~type_:[ Object ]
       ~properties:
         (Job_assigned_payload.of_the_job
         @ [
             Job_attempt.member "The attempt that is over.";
             Job_assigned_payload.holder "The DID of whoever did the job.";
             Job_made.on_event;
             ( "result",
               Author.schema ~ref_:(Author.ref Job_result.v)
                 ~description:
                   "The holder's own account of the work, when they gave one."
                 () );
           ])
       ~required:[ "jobId"; "jobType"; "attempt"; "holder" ]
       ~one_of:Job_yield.of_a_yield_job ())
