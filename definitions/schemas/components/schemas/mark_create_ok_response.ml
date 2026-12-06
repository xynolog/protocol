open Xynolog_protocol_schema

let v =
  Author.component "MarkCreateOkResponse"
    (Author.schema ~description:"The created annotation's identity."
       ~type_:[ Object ]
       ~properties:
         [
           ("annotationId", Author.schema ~ref_:(Author.ref Annotation_id.v) ());
         ]
       ~required:[ "annotationId" ] ())
