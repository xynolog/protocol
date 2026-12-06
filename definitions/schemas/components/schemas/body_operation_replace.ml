open Xynolog_protocol_schema

let v =
  Author.component "BodyOperationReplace"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "op",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "replace" ]
               () );
           ("oldItem", Author.schema ~ref_:(Author.ref Annotation_body.v) ());
           ("newItem", Author.schema ~ref_:(Author.ref Annotation_body.v) ());
         ]
       ~required:[ "op"; "oldItem"; "newItem" ]
       ())
