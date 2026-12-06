open Xynolog_protocol_schema

let v =
  Author.component "JobCompleteCommand"
    (Author.schema
       ~description:
         "A job's worker says the job is complete. The result it carries is \
          its verb's: a `mark` job's counts or the resource a `yield` job \
          made, or a decline from either. A completion whose result is the \
          other verb's is refused where the command is admitted."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Mark_job_complete_command.v) ();
           Author.schema ~ref_:(Author.ref Yield_job_complete_command.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                ("mark", Mark_job_complete_command.v);
                ("yield", Yield_job_complete_command.v);
              ]
            "jobType")
       ())
