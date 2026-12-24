open Xynolog_protocol_schema

let v =
  Author.component "MarkDeleteCommand"
    (Author.schema ~description:"Bus command to delete an annotation."
       ~type_:[ Object ]
       ~properties:
         [
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Authenticated user's DID, injected by the /bus/emit gateway. \
                  Clients do not set this."
               () );
           Instrument.on_command;
           ("annotationId", Author.schema ~ref_:(Author.ref Annotation_id.v) ());
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
         ]
       ~required:[ "annotationId" ] ())
