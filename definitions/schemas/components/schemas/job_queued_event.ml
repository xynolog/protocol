open Xynolog_protocol_schema

let v =
  Author.component "JobQueuedEvent"
    (Author.schema
       ~description:
         "What wakes workers for a pending job: sent when the job is created \
          and again at each tick while it waits. It carries the job \
          description less the job's input, so that a party deciding whether \
          to claim reads here what its claim would be matched against. It is \
          no offer of this job: a claim is answered with the next pending job \
          it matches."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Mark_job_queued_event.v) ();
           Author.schema ~ref_:(Author.ref Yield_job_queued_event.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                ("mark", Mark_job_queued_event.v);
                ("yield", Yield_job_queued_event.v);
              ]
            "jobType")
       ())
