open Xynolog_protocol_schema

let v =
  Author.component "BeckonHoverEvent"
    (Author.schema
       ~description:"Emitted when an annotation is hovered over for beckoning"
       ~type_:[ Object ]
       ~properties:
         [
           ( "annotationId",
             Author.schema
               ~any_of:
                 [
                   Author.schema ~ref_:(Author.ref Annotation_id.v) ();
                   Author.schema ~type_:[ Null ] ();
                 ]
               () );
         ]
       ~required:[ "annotationId" ] ())
