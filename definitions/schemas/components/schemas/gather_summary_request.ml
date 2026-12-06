open Xynolog_protocol_schema

let v =
  Author.component "GatherSummaryRequest"
    (Author.schema
       ~description:"Request to generate an AI summary of an annotation"
       ~type_:[ Object ]
       ~properties:
         [
           ("annotationId", Author.schema ~ref_:(Author.ref Annotation_id.v) ());
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
         ]
       ~required:[ "annotationId"; "resourceId" ]
       ())
