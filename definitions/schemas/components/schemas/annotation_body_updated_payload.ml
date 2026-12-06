open Xynolog_protocol_schema

let v =
  Author.component "AnnotationBodyUpdatedPayload"
    (Author.schema ~description:"Payload for mark:body-updated domain event"
       ~type_:[ Object ]
       ~properties:
         [
           ("annotationId", Author.schema ~ref_:(Author.ref Annotation_id.v) ());
           ( "operations",
             Author.schema ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Body_operation.v) ())
               () );
         ]
       ~required:[ "annotationId"; "operations" ]
       ())
