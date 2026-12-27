open Xynolog_protocol_schema

let v =
  Author.component "JobMetadata"
    (Author.schema
       ~description:
         "What the dispatcher records about a job beside its parameters. \
          `completedUnits` and `unitCursors` appear once a worker has \
          checkpointed. `retryCount` counts the times the queue has put the \
          job back to pending after a failure it classes as transient."
       ~type_:[ Object ]
       ~properties:
         [
           ( "id",
             Author.schema ~ref_:(Author.ref Job_id.v)
               ~description:
                 "The job's id: `job-` followed by 32 lowercase hex digits. \
                  They are a version 4 UUID's, without dashes, where somebody \
                  asked for the job. Where a `rule` did, they are derived from \
                  what is asked for (definitions/tables/steward/id_cases.ml)."
               () );
           ("type", Author.schema ~ref_:(Author.ref Job_type.v) ());
           ( "userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:Job_rule.requester () );
           Job_rule.beside_requester;
           ( "created",
             Author.schema
               ~description:
                 "When the job was created, as an ISO 8601 timestamp."
               ~type_:[ String ] () );
           ( "revision",
             Author.schema
               ~description:
                 "How many times the job has been written: 1 when it is \
                  created, and one more at every write after. Of two copies of \
                  a job, the one with the higher revision is the later, \
                  whichever arrived last."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ( "retryCount",
             Author.schema ~type_:[ Integer ] ~minimum:0.
               ~maximum:9007199254740991. () );
           ( "maxRetries",
             Author.schema
               ~description:
                 "How many transient failures the queue retries, which \
                  definitions/tables/jobs/budgets.ml states for each kind of \
                  job: 0 for one that yields a resource, whose re-run makes \
                  another; 1 for every other."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "completedUnits",
             Author.schema
               ~description:
                 "The units a worker has finished, merged across checkpoints \
                  and failures as a set."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
           ( "unitCursors",
             Author.schema
               ~description:
                 "The furthest each unit begun got, keyed by unit, with what \
                  it had counted there. A finished unit keeps its cursor: \
                  where it ended, and its final counts."
               ~type_:[ Object ]
               ~additional_properties:
                 (Author.schema ~ref_:(Author.ref Unit_cursor.v) ())
               () );
         ]
       ~required:
         [
           "id";
           "type";
           "userId";
           "created";
           "revision";
           "retryCount";
           "maxRetries";
         ]
       ~additional_properties:(Boolean_schema false) ())
