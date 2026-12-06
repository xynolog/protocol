open Xynolog_protocol_schema

let v =
  Author.component "MarkDeleteOk"
    (Author.schema
       ~description:
         "Success reply after deleting an annotation, matched to the \
          originating command by correlationId."
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~description:"The deleted annotation's identity."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "annotationId",
                     Author.schema ~ref_:(Author.ref Annotation_id.v) () );
                 ]
               ~required:[ "annotationId" ] () );
         ]
       ~required:[ "response" ] ())
