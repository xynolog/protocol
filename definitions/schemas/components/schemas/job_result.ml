open Xynolog_protocol_schema

let v =
  Author.component "JobResult"
    (Author.schema
       ~description:
         "What a job reports when it concludes without failing: a `mark` job's \
          counts, the resource a `yield` job made or what became of the \
          anchored text it was to add, or a decline from any. A result has no \
          discriminant of its own: the job description beside it says which \
          job it answers, and the four share no member, so each is told from \
          the others by what it alone carries."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Mark_job_done.v) ();
           Author.schema ~ref_:(Author.ref Yield_job_done.v) ();
           Author.schema ~ref_:(Author.ref Anchored_text_job_done.v) ();
           Author.schema ~ref_:(Author.ref Job_declined.v) ();
         ]
       ())
