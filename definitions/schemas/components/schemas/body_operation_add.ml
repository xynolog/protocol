open Xynolog_protocol_schema

let v =
  Author.component "BodyOperationAdd"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "op",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "add" ] ()
           );
           ("item", Author.schema ~ref_:(Author.ref Annotation_body.v) ());
         ]
       ~required:[ "op"; "item" ] ())
