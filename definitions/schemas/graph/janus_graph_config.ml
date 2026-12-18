open Xynolog_protocol_schema

let v =
  Author.schema_file "graph" "JanusGraphConfig"
    (Author.schema
       ~description:
         "A graph kept in a JanusGraph server, asked in Gremlin over HTTP, so \
          the server must serve HTTP. No service has been run against one."
       ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "janusgraph" ]
               () );
           ( "host",
             Author.schema ~description:"The server's host." ~type_:[ String ]
               ~min_length:1 () );
           ( "port",
             Author.schema
               ~description:"The port its Gremlin endpoint answers HTTP on."
               ~type_:[ Integer ] ~minimum:1. ~maximum:65535. () );
         ]
       ~required:[ "type"; "host"; "port" ]
       ~additional_properties:(Boolean_schema false) ())
