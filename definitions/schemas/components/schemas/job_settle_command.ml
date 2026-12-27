open Xynolog_protocol_schema

let v =
  Author.component "JobSettleCommand"
    (Author.schema
       ~description:
         "The holder of a job ends their attempt at it: it is done, it failed, \
          or they give it back. It is taken from the holder alone, and for the \
          attempt that is open."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Completed_job_settle_command.v) ();
           Author.schema ~ref_:(Author.ref Failed_job_settle_command.v) ();
           Author.schema ~ref_:(Author.ref Released_job_settle_command.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                ("completed", Completed_job_settle_command.v);
                ("failed", Failed_job_settle_command.v);
                ("released", Released_job_settle_command.v);
              ]
            "outcome")
       ())
