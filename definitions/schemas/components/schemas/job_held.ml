open Xynolog_protocol_schema

let v =
  Author.component "JobHeld"
    (Author.schema
       ~description:"That a worker of an account holds a job, which it claimed."
       ~type_:[ Object ]
       ~properties:
         [
           ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ());
           ( "worker",
             Author.schema
               ~ref_:(Author.ref Job_worker_id.v)
               ~description:
                 "The worker that claimed it. One that its program does not \
                  know is of an earlier run of it."
               () );
           Job_attempt.member "The attempt in which it holds the job.";
         ]
       ~required:[ "jobId"; "worker"; "attempt" ]
       ~additional_properties:(Boolean_schema false) ())
