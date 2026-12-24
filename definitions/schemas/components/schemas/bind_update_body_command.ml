open Xynolog_protocol_schema

let v =
  Author.component "BindUpdateBodyCommand"
    (Author.schema
       ~description:
         "Command payload sent on the bind:update-body bus channel to modify \
          annotation bodies."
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
           ( "annotationId",
             Author.schema
               ~ref_:(Author.ref Annotation_id.v)
               ~description:
                 "Branded AnnotationId of the annotation whose body is being \
                  updated"
               () );
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "Branded ResourceId of the resource the annotation belongs to"
               () );
           ( "operations",
             Author.schema ~description:"Ordered body-list edits to apply."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~ref_:(Author.ref Bind_body_operation.v) ())
               () );
         ]
       ~required:[ "annotationId"; "resourceId"; "operations" ]
       ())
