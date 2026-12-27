open Xynolog_protocol_schema

let v =
  Author.component "YieldJobParams"
    (Author.schema
       ~description:
         "The parameters of a `yield` job, told apart by what it `yields`."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Generation_job_params.v) ();
           Author.schema ~ref_:(Author.ref Anchored_text_job_params.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                (Job_yield.resource, Generation_job_params.v);
                (Job_yield.anchored_text, Anchored_text_job_params.v);
              ]
            "yields")
       ())
