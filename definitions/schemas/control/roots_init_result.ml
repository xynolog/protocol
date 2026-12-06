open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "RootsInitResult"
    (Author.schema ~title:"RootsInitResult"
       ~description:
         "The local directory where xynolog init created and registered the \
          knowledge base."
       ~type_:[ Object ]
       ~properties:
         [ ("path", Author.schema ~type_:[ String ] ~min_length:1 ()) ]
       ~required:[ "path" ] ~additional_properties:(Boolean_schema false) ())
