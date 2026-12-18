open Xynolog_protocol_schema

let v =
  Author.schema_file "librarian" "LibrarianEngineConfig"
    (Author.schema
       ~description:
         "The engine a Librarian actor asks: which it is, and where its \
          provider is reached."
       ~type_:[ Object ]
       ~properties:
         [
           ("engine", Author.schema ~ref_:(Author.ref Engine.v) ());
           ( "baseUrl",
             Author.schema
               ~description:"The address the provider's API is reached at."
               ~type_:[ String ] ~min_length:1 () );
           ( "apiKeyEnv",
             Author.schema
               ~description:
                 "The environment variable holding the provider's API key, for \
                  a provider that takes one \
                  (definitions/tables/inference/provider_keys.ml): required \
                  for one that always does."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:[ "engine"; "baseUrl" ]
       ~additional_properties:(Boolean_schema false) ())
