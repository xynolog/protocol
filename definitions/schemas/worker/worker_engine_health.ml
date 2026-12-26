open Xynolog_protocol_schema

let v =
  Author.schema_file "worker" "WorkerEngineHealth"
    (Author.schema
       ~description:
         "One engine at one knowledge base: which it is, the jobs it claims, \
          and what its claims can say of themselves (WORKER-CONTRACT V1)."
       ~type_:[ Object ]
       ~properties:
         [
           ( "engine",
             Author.schema ~ref_:(Author.ref Engine.v)
               ~description:
                 "The provider and model. Absent for one that reads files for \
                  their text, which has none."
               () );
           ( "jobs",
             Author.schema
               ~description:
                 "The jobs it takes, as it is listed with them where it claims."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Job_filter.v) ())
               ~min_items:1 () );
           ( "lastQueuedEventAt",
             Author.schema
               ~description:
                 "When it last heard of a job that waits, one it takes or not, \
                  or null."
               ~type_:[ String; Null ] ~format:Date_time () );
           ( "lastClaimAt",
             Author.schema
               ~description:
                 "When it was last given a job, or null. A claim answered with \
                  none pending is not one."
               ~type_:[ String; Null ] ~format:Date_time () );
           ( "lastFinishedAt",
             Author.schema
               ~description:"When a job it held last settled, or null."
               ~type_:[ String; Null ] ~format:Date_time () );
           ( "lastActivityAt",
             Author.schema ~description:"When it was last active, or null."
               ~type_:[ String; Null ] ~format:Date_time () );
           ( "activeJob",
             Author.schema ~description:"The job it holds, or null."
               ~any_of:
                 [
                   Author.schema ~ref_:(Author.ref Worker_active_job.v) ();
                   Author.schema ~type_:[ Null ] ();
                 ]
               () );
           ( "jobsCompleted",
             Author.schema
               ~description:
                 "How many jobs it has completed since the service started."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
         ]
       ~required:
         [
           "jobs";
           "lastQueuedEventAt";
           "lastClaimAt";
           "lastFinishedAt";
           "lastActivityAt";
           "activeJob";
           "jobsCompleted";
         ]
       ~additional_properties:(Boolean_schema false) ())
