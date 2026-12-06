open Xynolog_protocol_schema

let v =
  Author.component "JobCancelCommand"
    (Author.schema
       ~description:
         "A worker's settling of a running job it holds whose work it has \
          stopped for a cancellation — the queue moves the job to cancelled/. \
          Distinct from JobCancelRequest (the client→worker REQUEST to stop): \
          this is the worker announcing it did, so the running job is never \
          yanked to cancelled/ out from under a live worker (the roach-motel \
          race)."
       ~type_:[ Object ]
       ~properties:
         [
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Authenticated user's DID, injected by the /bus/emit gateway. \
                  Clients do not set this."
               () );
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
           ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ());
           ("jobType", Author.schema ~ref_:(Author.ref Job_type.v) ());
           ( "annotationId",
             Author.schema
               ~ref_:(Author.ref Annotation_id.v)
               ~description:
                 "Annotation this job is attached to, when applicable. Lets \
                  the UI route cancellation feedback to a specific annotation."
               () );
           ( "completedUnits",
             Author.schema
               ~description:
                 "The units the worker had finished when it stopped. Recorded \
                  on the cancelled job's metadata so the work already done \
                  stays visible."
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
       ~required:[ "resourceId"; "jobId"; "jobType" ]
       ())
