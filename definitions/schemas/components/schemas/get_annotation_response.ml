open Xynolog_protocol_schema

let v =
  Author.component "GetAnnotationResponse"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ("annotation", Author.schema ~ref_:(Author.ref Annotation.v) ());
           ( "resource",
             Author.schema
               ~any_of:
                 [
                   Author.schema ~ref_:(Author.ref Resource_descriptor.v) ();
                   Author.schema ~type_:[ Null ] ();
                 ]
               () );
           ( "resolvedResource",
             Author.schema
               ~any_of:
                 [
                   Author.schema ~ref_:(Author.ref Resource_descriptor.v) ();
                   Author.schema ~type_:[ Null ] ();
                 ]
               () );
         ]
       ~required:[ "annotation"; "resource"; "resolvedResource" ]
       ())
