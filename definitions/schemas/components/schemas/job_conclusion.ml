open Xynolog_protocol_schema

let v =
  Author.component "JobConclusion"
    (Author.schema
       ~description:
         "What the dispatcher says when it concludes a job itself, where no \
          worker's `job:complete` or `job:fail` says so: a cancellation, the \
          dead-worker sweep's conclusion, or the end of a job whose resource \
          will not come to have what the job needs. It is emitted once the \
          transition is written, reaches every client, and is recorded in the \
          job's resource's stream, as `job:cancelled` or `job:failed`."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Cancelled_job_conclusion.v) ();
           Author.schema ~ref_:(Author.ref Failed_job_conclusion.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                ("cancelled", Cancelled_job_conclusion.v);
                ("failed", Failed_job_conclusion.v);
              ]
            "outcome")
       ())
