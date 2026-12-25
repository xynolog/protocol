open Xynolog_protocol_schema

let v =
  Author.component "YieldJobCompleteCommand"
    (Author.schema
       ~description:
         "A `yield` job's worker says the job is complete, with what a `yield` \
          job reports."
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
           ( "jobType",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "yield" ] ()
           );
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
                 "The annotation the job's context was focused on, when it was \
                  focused on one. Lets a client route the completion to that \
                  annotation."
               () );
           ("result", Author.schema ~ref_:(Author.ref Yield_job_result.v) ());
           ( "durability",
             Author.schema ~ref_:(Author.ref Durability_evidence.v) () );
         ]
       ~required:[ "resourceId"; "jobId"; "jobType" ]
       ())
