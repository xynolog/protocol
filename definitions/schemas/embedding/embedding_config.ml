open Xynolog_protocol_schema

let v =
  Author.schema_file "embedding" "EmbeddingConfig"
    (Author.schema
       ~description:
         "The embedding provider a service asks for vectors, and what that \
          kind of provider needs to be asked: one of the providers \
          `xynolog-vectors` has, told apart by `type`. Two services that share \
          an index name the same provider and the same model: a vector is \
          compared only with vectors of the model that made it. A secret is \
          never a value here: a provider's key is named by the environment \
          variable that holds it."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Ollama_embedding_config.v) ();
           Author.schema ~ref_:(Author.ref Voyage_embedding_config.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                ("ollama", Ollama_embedding_config.v);
                ("voyage", Voyage_embedding_config.v);
              ]
            "type")
       ())
