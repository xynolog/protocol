open Xynolog_protocol_schema

let v =
  Author.component "JobDescription"
    (Author.schema
       ~description:
         "What a job is: its `jobType` and enough parameters to be well \
          formed. A `mark` job names its resource and, in its parameters, its \
          motivation. A `yield` job says what it yields, and names its context \
          or its resource."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Mark_job_description.v) ();
           Author.schema ~ref_:(Author.ref Yield_job_description.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                ("mark", Mark_job_description.v);
                ("yield", Yield_job_description.v);
              ]
            "jobType")
       ())
