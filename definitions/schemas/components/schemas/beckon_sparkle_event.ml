open Xynolog_protocol_schema

let v =
  Author.component "BeckonSparkleEvent"
    (Author.schema
       ~description:
         "Emitted when a sparkle effect is triggered on an annotation"
       ~type_:[ Object ]
       ~properties:
         [
           ("annotationId", Author.schema ~ref_:(Author.ref Annotation_id.v) ());
         ]
       ~required:[ "annotationId" ] ())
