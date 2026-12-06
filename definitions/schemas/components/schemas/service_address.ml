open Xynolog_protocol_schema

let v =
  Author.component "ServiceAddress"
    (Author.schema ~description:"The host and port a service listens at."
       ~type_:[ Object ]
       ~properties:
         [
           ("host", Author.schema ~type_:[ String ] ~min_length:1 ());
           ( "port",
             Author.schema ~type_:[ Integer ] ~minimum:1. ~maximum:65535. () );
         ]
       ~required:[ "host"; "port" ]
       ~additional_properties:(Boolean_schema false) ())
