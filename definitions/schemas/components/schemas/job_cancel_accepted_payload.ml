open Xynolog_protocol_schema

let v =
  Author.component "JobCancelAcceptedPayload"
    (Author.schema
       ~description:
         "Payload for job:cancel-accepted: somebody asked for a stop of a job \
          that is held. Its holder still holds it, and says how the attempt \
          ended. Nothing is tried again after this."
       ~type_:[ Object ]
       ~properties:
         (Job_assigned_payload.of_the_job
         @ [
             Job_attempt.member "The attempt that was open.";
             Job_assigned_payload.holder "The DID of whoever held the job.";
             Job_assigned_payload.cancel_requested_by;
           ])
       ~required:
         [ "jobId"; "jobType"; "attempt"; "holder"; "cancelRequestedBy" ]
       ~one_of:Job_yield.of_a_yield_job ())
