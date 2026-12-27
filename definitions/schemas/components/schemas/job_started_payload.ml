open Xynolog_protocol_schema

let v =
  Author.component "JobStartedPayload"
    (Author.schema ~description:"Payload for job:started domain event"
       ~type_:[ Object ]
       ~properties:
         [
           ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ());
           ("jobType", Author.schema ~ref_:(Author.ref Job_type.v) ());
           Job_yield.beside_job_type;
           ( "annotationId",
             Author.schema
               ~ref_:(Author.ref Annotation_id.v)
               ~description:
                 "Annotation this job is attached to, when applicable"
               () );
           ( "totalSteps",
             Author.schema ~type_:[ Integer ] ~minimum:0.
               ~maximum:9007199254740991. () );
         ]
       ~required:[ "jobId"; "jobType" ] ~one_of:Job_yield.of_a_yield_job ())
