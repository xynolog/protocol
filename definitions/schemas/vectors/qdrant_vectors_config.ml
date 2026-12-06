open Xynolog_protocol_schema

let v =
  Author.schema_file "vectors" "QdrantVectorsConfig"
    (Author.schema
       ~description:
         "A vector index kept in a Qdrant server, asked over its REST API with \
          a token."
       ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "qdrant" ]
               () );
           ( "host",
             Author.schema ~description:"The server's host." ~type_:[ String ]
               ~min_length:1 () );
           ( "port",
             Author.schema ~description:"The port its REST API listens on."
               ~type_:[ Integer ] ~minimum:1. ~maximum:65535. () );
           ( "tokenEnv",
             Author.schema
               ~description:
                 "The environment variable holding the token the service \
                  presents to the server on every request, which says what of \
                  the index it may read and write. The token is never a value \
                  here."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:[ "type"; "host"; "port"; "tokenEnv" ]
       ~additional_properties:(Boolean_schema false) ())
