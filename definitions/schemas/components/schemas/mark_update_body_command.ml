open Xynolog_protocol_schema

let v =
  Author.component "MarkUpdateBodyCommand"
    (Author.schema
       ~description:
         "Bus command to update an annotation's body with patch operations."
       ~type_:[ Object ]
       ~properties:
         [
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Authenticated user's DID, injected by the /bus/emit gateway. \
                  Clients do not set this."
               () );
           ("annotationId", Author.schema ~ref_:(Author.ref Annotation_id.v) ());
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
           ( "operations",
             Author.schema ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Body_operation.v) ())
               () );
         ]
       ~required:[ "annotationId"; "resourceId"; "operations" ]
       ())
