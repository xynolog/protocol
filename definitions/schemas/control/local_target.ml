open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "LocalTarget"
    (Author.schema ~title:"LocalTarget"
       ~description:
         "A local knowledge base, named explicitly: the operations that act on \
          one local stack and never resolve one for the caller (identity \
          administration, a service's run)."
       ~type_:[ Object ]
       ~properties:
         [
           ( "kind",
             Author.schema ~description:"Only a local stack." ~type_:[ String ]
               ~const:(String_literal "local") () );
           ( "root",
             Author.schema
               ~description:"The knowledge base's clone, by its path."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:[ "kind"; "root" ]
       ~additional_properties:(Boolean_schema false) ())
