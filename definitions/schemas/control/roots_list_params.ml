open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "RootsListParams"
    (Author.schema ~title:"RootsListParams" ~description:"roots.list's params."
       ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Api_version.v)
               ~description:
                 "The version of the control API the request is written to."
               () );
         ]
       ~required:[ "apiVersion" ] ~additional_properties:(Boolean_schema false)
       ())
