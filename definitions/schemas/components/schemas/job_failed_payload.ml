open Xynolog_protocol_schema

let v =
  Author.component "JobFailedPayload"
    (Author.schema
       ~description:
         "Payload for job:failed: an attempt ended without the work done, by \
          its holder's word. The judgments are kept beside the words, since \
          nobody can work them out of the words again."
       ~type_:[ Object ]
       ~properties:
         (Job_assigned_payload.of_the_job
         @ [
             Job_attempt.member "The attempt that is over.";
             Job_assigned_payload.holder "The DID of whoever held the job.";
             ( "error",
               Author.schema ~description:"What went wrong, in words."
                 ~type_:[ String ] () );
             ( "failureClass",
               Author.schema ~ref_:(Author.ref Failure_class.v) () );
             ( "willRetry",
               Author.schema
                 ~description:
                   "Whether the job waits again, as the dispatcher decided. \
                    Without it a reader of the log cannot tell one job that is \
                    tried several times from several that failed."
                 ~type_:[ Boolean ] () );
             Job_made.on_event;
           ])
       ~required:
         [ "jobId"; "jobType"; "attempt"; "holder"; "error"; "willRetry" ]
       ~one_of:Job_yield.of_a_yield_job ())
