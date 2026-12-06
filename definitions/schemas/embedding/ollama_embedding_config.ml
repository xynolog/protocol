open Xynolog_protocol_schema

let v =
  Author.schema_file "embedding" "OllamaEmbeddingConfig"
    (Author.schema ~description:"An embedding model served by an Ollama."
       ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "ollama" ]
               () );
           ( "model",
             Author.schema
               ~description:
                 "The model asked for, by the name the Ollama serves it under."
               ~type_:[ String ] ~min_length:1 () );
           ( "baseUrl",
             Author.schema
               ~description:
                 "The address the Ollama's API is reached at \
                  (`http://host:11434`)."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:[ "type"; "model"; "baseUrl" ]
       ~additional_properties:(Boolean_schema false) ())
