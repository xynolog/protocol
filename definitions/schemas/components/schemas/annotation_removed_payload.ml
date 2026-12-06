open Xynolog_protocol_schema

let v =
  Author.component "AnnotationRemovedPayload"
    (Author.schema ~description:"Payload for mark:removed domain event"
       ~type_:[ Object ]
       ~properties:
         [
           ("annotationId", Author.schema ~ref_:(Author.ref Annotation_id.v) ());
         ]
       ~required:[ "annotationId" ] ())
