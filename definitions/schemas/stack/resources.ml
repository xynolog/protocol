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
                   ( "memory",
                     Author.schema
                       ~description:
                         "The memory ceiling: a whole number of gigabytes or \
                          megabytes, `8G` or `512M`."
                       ~type_:[ String ] ~pattern:"^[1-9][0-9]*[GM]$" () );
                 ]
               ~required:[ "memory" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "limits" ] ~additional_properties:(Boolean_schema false) ())
