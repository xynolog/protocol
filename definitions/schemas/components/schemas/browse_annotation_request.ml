open Xynolog_protocol_schema

let v =
  Author.component "BrowseAnnotationRequest"
    (Author.schema ~description:"Request to browse a single annotation"
       ~type_:[ Object ]
       ~properties:
         [
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
           ("annotationId", Author.schema ~ref_:(Author.ref Annotation_id.v) ());
         ]
       ~required:[ "resourceId"; "annotationId" ]
       ())
