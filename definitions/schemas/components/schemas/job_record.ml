open Xynolog_protocol_schema

let v =
  Author.component "JobRecord"
    (Author.schema
       ~description:
         "One job as the queue stores it: the job, and beside it what its \
          holder alone is told and what the dispatcher knows of the record. \
          Where the queue keeps these records is the job storage layout, \
          definitions/tables/jobs/storage.ml."
       ~type_:[ Object ]
       ~properties:
         [
           ("job", Author.schema ~ref_:(Author.ref Job.v) ());
           ( "context",
             Author.schema
               ~ref_:(Author.ref Gathered_context.v)
               ~description:
                 "What a job that yields a resource makes it from: the \
                  `context` of its `job:create`. On such a job, and on no \
                  other."
               () );
           ( "events",
             Author.schema
               ~description:
                 "How many of the job's events the log of its resource had \
                  when the dispatcher was last told, the making of the job's \
                  resource counted as one."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "made",
             Author.schema ~ref_:(Author.ref Job_made.v)
               ~description:
                 "What was made for the job, as the dispatcher was last told."
               () );
         ]
       ~required:[ "job"; "events" ]
       ~additional_properties:(Boolean_schema false) ())
