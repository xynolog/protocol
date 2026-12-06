open Xynolog_protocol_schema

let v =
  Author.component "JobFilter"
    (Author.schema
       ~description:
         "Some jobs, named by fields of the job description: a partial \
          description, at the description's own paths. A job matches when \
          every field stated here equals the job's. A `mark` filter always \
          states its motivation."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Mark_job_filter.v) ();
           Author.schema ~ref_:(Author.ref Yield_job_filter.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [ ("mark", Mark_job_filter.v); ("yield", Yield_job_filter.v) ]
            "jobType")
       ())
