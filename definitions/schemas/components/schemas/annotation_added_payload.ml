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
           ( "jobId",
             Author.schema ~ref_:(Author.ref Job_id.v)
               ~description:
                 "The job this annotation was added for, as the command that \
                  carried it cited it. Absent where it cited none."
               () );
         ]
       ~required:[ "annotation" ] ())
