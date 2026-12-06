open Xynolog_protocol_schema

let v =
  Author.component "JobCheckpointCommand"
    (Author.schema
       ~description:
         "Command to persist a running job's completed-unit checkpoint AT unit \
          completion. Distinct from JobFailCommand's checkpoint, which lands \
          only on a clean failure: a worker that dies (crash/OOM/kill) never \
          emits job:fail, so this durable, unthrottled write is what lets the \
          janitor's stale-running recovery resume a dead worker's job rather \
          than redo its finished units."
       ~type_:[ Object ]
       ~properties:
         [
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Authenticated user's DID, injected by the /bus/emit gateway. \
                  Clients do not set this."
               () );
           ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ());
           ( "completedUnits",
             Author.schema
               ~description:
                 "Entity-type units whose annotations have been fully emitted \
                  so far. Unioned into the running job's metadata checkpoint; \
                  a retry after recovery skips them."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
           ( "unitCursors",
             Author.schema
               ~description:
                 "The furthest each unit begun got, keyed by unit, with what \
                  it had counted there — the grain `completedUnits` cannot \
                  express. A unit named in `completedUnits` is stated here \
                  too, by the cursor it ended at: a later attempt skips it \
                  whole and counts it by that cursor. A cursor never says a \
                  unit is finished; only `completedUnits` does. Merged \
                  monotonically per unit, finished or not: a stale snapshot \
                  must never move a cursor backward."
               ~type_:[ Object ]
               ~additional_properties:
                 (Author.schema ~ref_:(Author.ref Unit_cursor.v) ())
               () );
         ]
       ~required:[ "jobId"; "completedUnits" ]
       ())
