open Xynolog_protocol_schema

let v =
  Author.component "BindBodyOperation"
    (Author.schema
       ~description:
         "One edit to a linking annotation's body list: add or remove a body \
          item, or replace an existing one."
       ~type_:[ Object ]
       ~properties:
         [
           ( "op",
             Author.schema ~description:"The type of body operation"
               ~type_:[ String ]
               ~enum:
                 [
                   String_literal "add";
                   String_literal "remove";
                   String_literal "replace";
                 ]
               () );
           ( "item",
             Author.schema
               ~ref_:(Author.ref Annotation_body.v)
               ~description:"Body item for add operations" () );
           ( "oldItem",
             Author.schema
               ~ref_:(Author.ref Annotation_body.v)
               ~description:"Previous body item for replace operations" () );
           ( "newItem",
             Author.schema
               ~ref_:(Author.ref Annotation_body.v)
               ~description:"Replacement body item for replace operations" () );
         ]
       ~required:[ "op" ] ())
