open Xynolog_protocol_schema

let v =
  Author.component "GatherAnnotationComplete"
    (Author.schema
       ~description:
         "Completion payload emitted on the gather:annotation-complete bus \
          channel when annotation context gathering finishes."
       ~type_:[ Object ]
       ~properties:
         [
           ( "annotationId",
             Author.schema
               ~ref_:(Author.ref Annotation_id.v)
               ~description:
                 "Branded AnnotationId of the annotation whose context was \
                  gathered"
               () );
           ( "response",
             Author.schema
               ~ref_:(Author.ref Gathered_context.v)
               ~description:
                 "The gathered annotation context (unified GatheredContext, \
                  focus.kind:'annotation')"
               () );
         ]
       ~required:[ "annotationId"; "response" ]
       ())
