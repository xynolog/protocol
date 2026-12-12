open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "RuntimeStartParams"
    (Author.schema ~title:"RuntimeStartParams"
       ~description:"runtime.start's params: what xynolog runtime start takes."
       ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Api_version.v)
               ~description:
                 "The version of the control API the request is written to."
               () );
           ( "runtime",
             Author.schema ~ref_:(Author.ref Runtime.v)
               ~description:"The container runtime to start." () );
         ]
       ~required:[ "apiVersion"; "runtime" ]
       ~additional_properties:(Boolean_schema false) ())
