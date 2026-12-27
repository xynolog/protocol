open Xynolog_protocol_schema

let v =
  Author.component "JobCancelledPayload"
    (Author.schema
       ~description:
         "Payload for job:cancelled: the job stopped, because somebody asked. \
          Its holder let go of it after that, or nobody held it and it ended \
          at once, without `attempt` and `holder`."
       ~type_:[ Object ]
       ~properties:
         (Job_assigned_payload.of_the_job
         @ [
             Job_attempt.member "The attempt that is over, if one was open.";
             Job_assigned_payload.holder "The DID of whoever let go of the job.";
           ]
         @ Job_assigned_payload.for_whom
         @ [
             Job_assigned_payload.asked_of;
             Job_assigned_payload.cancel_requested_by;
             Job_made.on_event;
           ])
       ~required:[ "jobId"; "jobType"; "requester"; "cancelRequestedBy" ]
       ~one_of:Job_yield.of_a_yield_job ())
