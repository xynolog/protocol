open Xynolog_protocol_schema

let v =
  Author.component "YieldJobRequest"
    (Author.schema
       ~description:
         "What a `yield` job is asked to make, as everybody is told it, told \
          apart by what it `yields`: all of its parameters but the `context` a \
          resource is made from."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Generation_job_request.v) ();
           Author.schema ~ref_:(Author.ref Anchored_text_job_params.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                (Job_yield.resource, Generation_job_request.v);
                (Job_yield.anchored_text, Anchored_text_job_params.v);
              ]
            "yields")
       ())
