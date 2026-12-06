open Xynolog_protocol_schema

let v =
  Author.schema_file "stack" "HostPort"
    (Author.schema ~title:"HostPort"
       ~description:"Where somebody else's daemon listens." ~type_:[ Object ]
       ~properties:
         [
           ( "host",
             Author.schema
               ~description:
                 "A host name or address the stack's containers can reach."
               ~type_:[ String ] ~min_length:1 () );
           ( "port",
             Author.schema ~description:"The port it listens on."
               ~type_:[ Integer ] ~minimum:1. ~maximum:65535. () );
         ]
       ~required:[ "host"; "port" ]
       ~additional_properties:(Boolean_schema false) ())
