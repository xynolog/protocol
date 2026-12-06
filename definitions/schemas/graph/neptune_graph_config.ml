open Xynolog_protocol_schema

let v =
  Author.schema_file "graph" "NeptuneGraphConfig"
    (Author.schema
       ~description:
         "A graph kept in Amazon Neptune, asked in Gremlin. No service has \
          been run against one."
       ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "neptune" ]
               () );
           ( "endpoint",
             Author.schema ~description:"The cluster's endpoint: its host name."
               ~type_:[ String ] ~min_length:1 () );
           ( "port",
             Author.schema
               ~description:"The port its Gremlin endpoint listens on."
               ~type_:[ Integer ] ~minimum:1. ~maximum:65535. () );
         ]
       ~required:[ "type"; "endpoint"; "port" ]
       ~additional_properties:(Boolean_schema false) ())
