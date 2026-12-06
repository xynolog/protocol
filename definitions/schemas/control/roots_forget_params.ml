open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "RootsForgetParams"
    (Author.schema ~title:"RootsForgetParams"
       ~description:"roots.forget's params." ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Api_version.v)
               ~description:
                 "The version of the control API the request is written to."
               () );
           ( "root",
             Author.schema
               ~description:
                 "The registered root to forget: its path, or its basename \
                  when only one registered root has it."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:[ "apiVersion"; "root" ]
       ~additional_properties:(Boolean_schema false) ())
