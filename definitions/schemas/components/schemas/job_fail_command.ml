open Xynolog_protocol_schema

let v =
  Author.component "JobFailCommand"
    (Author.schema ~description:"Command to mark a job as failed"
       ~type_:[ Object ]
       ~properties:
         [
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Authenticated user's DID, injected by the /bus/emit gateway. \
                  Clients do not set this."
               () );
           Instrument.on_command;
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
           ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ());
           ("jobType", Author.schema ~ref_:(Author.ref Job_type.v) ());
           ( "attempt",
             Author.schema
               ~description:
                 "Which attempt produced this event, 1-based (a first run is \
                  1). ALWAYS present: the queue re-runs a failed job silently, \
                  so an operator reading progress or a terminal record has no \
                  other way to tell a re-run from a first run — and provider \
                  spend, already counted in xynolog_inference_tokens_total, \
                  cannot be attributed to a repeated document without it. \
                  Stated rather than inferred from absence, because 'attempt \
                  1' is a fact the emitter always knows."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ( "annotationId",
             Author.schema
               ~ref_:(Author.ref Annotation_id.v)
               ~description:
                 "Annotation this job is attached to, when applicable. Lets \
                  the UI route failure feedback (error toast, revert state) to \
                  a specific annotation."
               () );
           ("error", Author.schema ~type_:[ String ] ());
           ( "completedUnits",
             Author.schema
               ~description:
                 "Entity-type units whose annotations were fully emitted \
                  before this failure (checkpointed resume). The queue records \
                  them on the retried job's metadata; a retried claim skips \
                  them so completed work is neither redone nor duplicated."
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
           ("failureClass", Author.schema ~ref_:(Author.ref Failure_class.v) ());
           ( "willRetry",
             Author.schema
               ~description:
                 "Whether the queue will re-queue this job for another \
                  attempt. Computed by the worker from the SAME rule the queue \
                  applies when it takes the failure \
                  (definitions/tables/jobs/retry_cases.ml, which every SDK and \
                  the dispatcher run) using the retry budget carried on the \
                  claimed record. FALSE (or absent) means this failure is \
                  TERMINAL: a client's job-watch stream ends here. TRUE means \
                  the work continues on a fresh attempt — the failure is an \
                  event, not the end, and a stream that terminated on it would \
                  report a recovering run as a failed one."
               ~type_:[ Boolean ] () );
           ( "durability",
             Author.schema ~ref_:(Author.ref Durability_evidence.v) () );
         ]
       ~required:[ "resourceId"; "jobId"; "jobType"; "error" ]
       ())
