open Xynolog_protocol_schema

let v =
  Author.schema_file "worker" "WorkerConfig"
    (Author.schema
       ~description:
         "Everything a worker reads at boot: nothing in it is defaulted by the \
          worker. The launcher writes one for each worker of the machine, from \
          the knowledge bases that worker is switched on for: each local one \
          as its start places it, from its stack documents, and each added by \
          `xynolog worker kb add`. The engines are the worker's own where the \
          machine defines it, and the knowledge base's where that does. The \
          worker reads it from the path its `--config` flag names (its image \
          passes `/etc/xynolog/worker.json`). Whoever starts a worker another \
          way writes the same document: this schema is the contract, and a \
          worker needs no launcher. Started without `--config`, or with a path \
          that names no file, the worker refuses to start and says which. No \
          secret is a value here: a provider's key is named by the environment \
          variable that holds it, and the key the worker signs in with at \
          every knowledge base is `XYNOLOG_OIDC_CLIENT_KEY` in its \
          environment, an RSA private key; each knowledge base names the \
          client that holds its public half there. A document that is not this \
          schema's is refused at boot, by its first fault \
          (definitions/tables/service_environment/boot_refusals.ml's \
          `invalid`)."
       ~type_:[ Object ]
       ~properties:
         [
           ( "knowledgeBases",
             Author.schema
               ~description:
                 "The knowledge bases this worker does jobs for. At each it \
                  signs in, confirms which knowledge base it reached and \
                  claims for its engines, apart from every other: one \
                  knowledge base's trouble stops that knowledge base's work \
                  alone (`contract/WORKER-SERVICE.md` § Knowledge bases). No \
                  two name one `domain`, which the worker refuses at boot."
               ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~ref_:(Author.ref Worker_knowledge_base_config.v)
                    ())
               ~min_items:1 () );
           ( "modelCatalogue",
             Author.schema
               ~description:
                 "The path of a model catalogue file: what each model of a \
                  provider can take, for the providers whose own APIs do not \
                  say (`google`, `openai`, `together`). A worker with an \
                  engine of one of those providers refuses to start where the \
                  file cannot be read, and where it states nothing of that \
                  engine's model. A worker with no such engine does not read \
                  it."
               ~type_:[ String ] ~min_length:1 () );
           ( "port",
             Author.schema
               ~description:"The port the worker answers `/health` on."
               ~type_:[ Integer ] ~minimum:1. ~maximum:65535. () );
           ("logLevel", Author.schema ~ref_:(Author.ref Log_level.v) ());
           ("logFormat", Author.schema ~ref_:(Author.ref Log_format.v) ());
         ]
       ~required:
         [ "knowledgeBases"; "modelCatalogue"; "port"; "logLevel"; "logFormat" ]
       ~additional_properties:(Boolean_schema false) ())
