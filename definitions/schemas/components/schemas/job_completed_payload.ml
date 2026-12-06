open Xynolog_protocol_schema

let v =
  Author.component "JobCompletedPayload"
    (Author.schema ~description:"Payload for job:completed domain event"
       ~type_:[ Object ]
       ~properties:
         [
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
                 "Annotation this job was attached to, when applicable"
               () );
           ( "totalSteps",
             Author.schema ~type_:[ Integer ] ~minimum:0.
               ~maximum:9007199254740991. () );
           ( "foundCount",
             Author.schema ~description:"For detection: total entities found"
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "resultResourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:"For generation: ID of generated resource" () );
           ( "annotationUri",
             Author.schema
               ~description:
                 "For generation: URI of annotation that triggered generation"
               ~type_:[ String ] () );
           ( "result",
             Author.schema ~description:"Full result object for extensibility"
               ~type_:[ Object ] ~additional_properties:(Boolean_schema true) ()
           );
           ( "durability",
             Author.schema ~ref_:(Author.ref Durability_evidence.v) () );
         ]
       ~required:[ "jobId"; "jobType" ] ())
