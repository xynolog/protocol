open Xynolog_protocol_schema

let v =
  Author.component "AnnotationAddedPayload"
    (Author.schema ~description:"Payload for mark:added domain event"
       ~type_:[ Object ]
       ~properties:
         [
           ("annotation", Author.schema ~ref_:(Author.ref Annotation.v) ());
           ( "contentChecksum",
             Author.schema
               ~description:"SHA-256 of resource content at annotation time"
               ~type_:[ String ] () );
         ]
       ~required:[ "annotation" ] ())
