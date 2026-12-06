open Xynolog_protocol_schema

let v =
  Author.component "MarkJobParams"
    (Author.schema
       ~description:
         "The parameters of a `mark` job, told apart by `motivation`. Each \
          motivation takes its own parameters and no others: a parameter a job \
          does not take is refused where the job is created."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Highlighting_job_params.v) ();
           Author.schema ~ref_:(Author.ref Commenting_job_params.v) ();
           Author.schema ~ref_:(Author.ref Assessing_job_params.v) ();
           Author.schema ~ref_:(Author.ref Linking_job_params.v) ();
           Author.schema ~ref_:(Author.ref Tagging_job_params.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                ("highlighting", Highlighting_job_params.v);
                ("commenting", Commenting_job_params.v);
                ("assessing", Assessing_job_params.v);
                ("linking", Linking_job_params.v);
                ("tagging", Tagging_job_params.v);
              ]
            "motivation")
       ())
