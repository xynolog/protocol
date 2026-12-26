open Xynolog_protocol_schema

let v =
  Author.schema_file "worker" "WorkerModelEngineConfig"
    (Author.schema
       ~description:
         "An engine a worker runs that has a model: which it is, the jobs the \
          worker claims to do with it, and where its provider is reached."
       ~type_:[ Object ]
       ~properties:
         [
           ("engine", Author.schema ~ref_:(Author.ref Engine.v) ());
           ( "jobs",
             Author.schema
               ~description:
                 "The jobs the worker claims to do with this engine, as a \
                  claim names them (`job:claim`'s `accepts`): it claims with \
                  these filters and no other. None is for an anchored text, \
                  which the worker refuses at boot \
                  (definitions/tables/worker/messages.ml's `text-by-a-model`)."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Job_filter.v) ())
               ~min_items:1 () );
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
       ~required:[ "engine"; "jobs"; "baseUrl" ]
       ~additional_properties:(Boolean_schema false) ())
