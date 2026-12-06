open Xynolog_protocol_schema

let v =
  Author.component "GatherAnnotationRequest"
    (Author.schema
       ~description:
         "Request payload sent on the gather:requested bus channel to gather \
          context for an annotation."
       ~type_:[ Object ]
       ~properties:
         [
           ( "annotationId",
             Author.schema
               ~ref_:(Author.ref Annotation_id.v)
               ~description:
                 "Branded AnnotationId of the annotation to gather context for"
               () );
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "Branded ResourceId of the resource the annotation belongs to"
               () );
           ( "options",
             Author.schema ~ref_:(Author.ref Gather_annotation_options.v) () );
         ]
       ~required:[ "annotationId"; "resourceId" ]
       ())
