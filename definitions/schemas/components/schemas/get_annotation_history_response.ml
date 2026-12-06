open Xynolog_protocol_schema

let v =
  Author.component "GetAnnotationHistoryResponse"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "events",
             Author.schema ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Attributed_event.v) ())
               () );
           ( "total",
             Author.schema ~type_:[ Integer ] ~minimum:0.
               ~maximum:9007199254740991. () );
           ("annotationId", Author.schema ~ref_:(Author.ref Annotation_id.v) ());
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
         ]
       ~required:[ "events"; "total"; "annotationId"; "resourceId" ]
       ())
