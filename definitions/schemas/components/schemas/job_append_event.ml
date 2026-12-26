open Xynolog_protocol_schema

let v =
  Author.component "JobAppendEvent"
    (Author.schema
       ~description:
         "One event of a job, as the dispatcher has the Archivist append it."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Assigned_job_append.v) ();
           Author.schema ~ref_:(Author.ref Cancel_accepted_job_append.v) ();
           Author.schema ~ref_:(Author.ref Released_job_append.v) ();
           Author.schema ~ref_:(Author.ref Completed_job_append.v) ();
           Author.schema ~ref_:(Author.ref Failed_job_append.v) ();
           Author.schema ~ref_:(Author.ref Cancelled_job_append.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                ("job:assigned", Assigned_job_append.v);
                ("job:cancel-accepted", Cancel_accepted_job_append.v);
                ("job:released", Released_job_append.v);
                ("job:completed", Completed_job_append.v);
                ("job:failed", Failed_job_append.v);
                ("job:cancelled", Cancelled_job_append.v);
              ]
            "type")
       ())
