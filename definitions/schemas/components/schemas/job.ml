open Xynolog_protocol_schema

let v =
  Author.component "Job"
    (Author.schema
       ~description:
         "A job as the dispatcher holds it. Its `status` decides which \
          timestamps and outcome fields it carries. It is what a claim returns \
          (`job:claimed`, always `running`) and what the queue stores, inside \
          a JobRecord."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Job_pending.v) ();
           Author.schema ~ref_:(Author.ref Job_running.v) ();
           Author.schema ~ref_:(Author.ref Job_complete.v) ();
           Author.schema ~ref_:(Author.ref Job_failed.v) ();
           Author.schema ~ref_:(Author.ref Job_cancelled.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                ("pending", Job_pending.v);
                ("running", Job_running.v);
                ("complete", Job_complete.v);
                ("failed", Job_failed.v);
                ("cancelled", Job_cancelled.v);
              ]
            "status")
       ())
