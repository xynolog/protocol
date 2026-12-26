open Xynolog_protocol_schema

let v =
  Author.component "JobResult"
    (Author.schema
       ~description:
         "What the holder of a job says of it once it is done: a `mark` job's \
          counts, how a `yield` job's resource was written or what became of \
          the anchored text it was to add, or a decline from any. A result has \
          no discriminant of its own: the job says which it is, and the four \
          share no member, so each is told from the others by what it alone \
          carries. What was made is no part of it: the record says that \
          (JobMade)."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Mark_job_done.v) ();
           Author.schema ~ref_:(Author.ref Yield_job_done.v) ();
           Author.schema ~ref_:(Author.ref Anchored_text_job_done.v) ();
           Author.schema ~ref_:(Author.ref Job_declined.v) ();
         ]
       ())
