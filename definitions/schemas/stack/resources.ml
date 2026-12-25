open Xynolog_protocol_schema

let v =
  Author.schema_file "stack" "Resources"
    (Author.schema ~title:"Resources"
       ~description:"What a container is given, in Kubernetes' spelling."
       ~type_:[ Object ]
       ~properties:
         [
           ( "limits",
             Author.schema ~description:"The most a container may use."
               ~type_:[ Object ]
               ~properties:
                 [
                   ("memory", Author.schema ~ref_:(Author.ref Memory_limit.v) ());
                 ]
               ~required:[ "memory" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "limits" ] ~additional_properties:(Boolean_schema false) ())
