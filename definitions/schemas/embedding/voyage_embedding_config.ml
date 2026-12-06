open Xynolog_protocol_schema

let v =
  Author.schema_file "embedding" "VoyageEmbeddingConfig"
    (Author.schema
       ~description:
         "An embedding model served by Voyage AI. No service has been run \
          against Voyage itself."
       ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "voyage" ]
               () );
           ( "model",
             Author.schema
               ~description:"The model asked for, by Voyage's name for it."
               ~type_:[ String ] ~min_length:1 () );
           ( "endpoint",
             Author.schema
               ~description:
                 "The whole address of Voyage's embeddings call \
                  (`https://api.voyageai.com/v1/embeddings`)."
               ~type_:[ String ] ~min_length:1 () );
           ( "apiKeyEnv",
             Author.schema
               ~description:
                 "The environment variable holding the Voyage API key. The key \
                  is never a value here."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:[ "type"; "model"; "endpoint"; "apiKeyEnv" ]
       ~additional_properties:(Boolean_schema false) ())
