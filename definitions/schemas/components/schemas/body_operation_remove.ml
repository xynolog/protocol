open Xynolog_protocol_schema

let v =
  Author.component "BodyOperationRemove"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "op",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "remove" ]
               () );
           ("item", Author.schema ~ref_:(Author.ref Annotation_body.v) ());
         ]
       ~required:[ "op"; "item" ] ())
