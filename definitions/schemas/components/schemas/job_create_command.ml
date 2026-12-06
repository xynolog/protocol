open Xynolog_protocol_schema

let v =
  Author.component "JobCreateCommand"
    (Author.schema
       ~description:
         "Create a job. A job description is its `jobType` and enough \
          parameters to be well formed: a `mark` job names its resource and, \
          in its parameters, its motivation; a `yield` job names its context."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Mark_job_create_command.v) ();
           Author.schema ~ref_:(Author.ref Yield_job_create_command.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                ("mark", Mark_job_create_command.v);
                ("yield", Yield_job_create_command.v);
              ]
            "jobType")
       ())
