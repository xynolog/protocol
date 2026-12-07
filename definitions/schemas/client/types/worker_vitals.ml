open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "WorkerVitals"
    (Author.schema ~title:"WorkerVitals"
       ~description:
         "What a worker can say of itself at any moment \
          (contract/WORKER-CONTRACT.md V1): what a worker's claims hand it as \
          `vitals`, and what the worker service answers of each engine beside \
          the engine and its jobs \
          (definitions/schemas/worker/worker_engine_health.ml)."
       ~type_:[ Object ]
       ~properties:
         [
           ( "lastQueuedEventAt",
             Author.schema
               ~ref_:
                 (Author.ref_at Worker_engine_health.v
                    "/properties/lastQueuedEventAt")
               () );
           ( "lastClaimAt",
             Author.schema
               ~ref_:
                 (Author.ref_at Worker_engine_health.v "/properties/lastClaimAt")
               () );
           ( "lastFinishedAt",
             Author.schema
               ~ref_:
                 (Author.ref_at Worker_engine_health.v
                    "/properties/lastFinishedAt")
               () );
           ( "lastActivityAt",
             Author.schema
               ~ref_:
                 (Author.ref_at Worker_engine_health.v
                    "/properties/lastActivityAt")
               () );
           ( "activeJob",
             Author.schema
               ~ref_:
                 (Author.ref_at Worker_engine_health.v "/properties/activeJob")
               () );
           ( "jobsCompleted",
             Author.schema
               ~ref_:
                 (Author.ref_at Worker_engine_health.v
                    "/properties/jobsCompleted")
               () );
         ]
       ~required:
         [
           "lastQueuedEventAt";
           "lastClaimAt";
           "lastFinishedAt";
           "lastActivityAt";
           "activeJob";
           "jobsCompleted";
         ]
       ~additional_properties:(Boolean_schema false) ())
