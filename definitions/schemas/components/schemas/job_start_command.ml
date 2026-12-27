open Xynolog_protocol_schema

let v =
  Author.component "JobStartCommand"
    (Author.schema ~description:"Command to start a job" ~type_:[ Object ]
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
           Job_yield.beside_job_type;
           ( "annotationId",
             Author.schema
               ~ref_:(Author.ref Annotation_id.v)
               ~description:
                 "Annotation this job is attached to, when applicable. Set for \
                  annotation-scoped jobs like generation (from a specific \
                  reference). Unset for resource-scoped jobs like bulk \
                  reference/tag/highlight detection."
               () );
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
         ]
       ~required:[ "resourceId"; "jobId"; "jobType" ]
       ~one_of:Job_yield.of_a_yield_job ())
