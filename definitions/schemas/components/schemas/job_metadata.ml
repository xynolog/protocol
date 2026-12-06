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
                 "The job's id: `job-` followed by a version 4 UUID written as \
                  32 lowercase hex digits, without dashes."
               () );
           ("type", Author.schema ~ref_:(Author.ref Job_type.v) ());
           ( "userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "The DID of the principal whose `job:create` created the job."
               () );
           ( "created",
             Author.schema
               ~description:
                 "When the job was created, as an ISO 8601 timestamp."
               ~type_:[ String ] () );
           ( "retryCount",
             Author.schema ~type_:[ Integer ] ~minimum:0.
               ~maximum:9007199254740991. () );
           ( "maxRetries",
             Author.schema
               ~description:
                 "How many transient failures the queue retries: 0 for \
                  generation, whose re-run produces different content; 1 for \
                  every other type."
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
         [ "id"; "type"; "userId"; "created"; "retryCount"; "maxRetries" ]
       ~additional_properties:(Boolean_schema false) ())
