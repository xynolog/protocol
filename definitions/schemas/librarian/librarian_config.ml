open Xynolog_protocol_schema

let v =
  Author.schema_file "librarian" "LibrarianConfig"
    (Author.schema
       ~description:
         "Everything a Librarian reads at boot: nothing in it is defaulted by \
          the Librarian. Whoever starts a Librarian writes it, from the \
          knowledge base's stack documents, and the Librarian reads it from \
          the path its `--config` flag names. This schema is the contract, and \
          a Librarian needs no launcher. Started without `--config`, or with a \
          path that names no file, the Librarian refuses to start and says \
          which. No secret is a value here: the graph database's password, an \
          embedding provider's key and a model provider's key are each named \
          by the environment variable that holds it, and the Librarian's own \
          service account is `XYNOLOG_OIDC_CLIENT_ID` and \
          `XYNOLOG_OIDC_CLIENT_SECRET` in its environment. A document that is \
          not this schema's is refused at boot, by its first fault \
          (definitions/tables/service_environment/boot_refusals.ml's \
          `invalid`)."
       ~type_:[ Object ]
       ~properties:
         [
           ("kb", Author.schema ~ref_:(Author.ref Kb_identity.v) ());
           ( "gatewayUrl",
             Author.schema
               ~description:
                 "The URL the Librarian reaches the gateway at: its route to \
                  the bus."
               ~type_:[ String ] ~min_length:1 () );
           ( "identity",
             Author.schema
               ~ref_:(Author.ref Service_identity.v)
               ~description:
                 "The issuer the Librarian's service account signs in at."
               () );
           ( "archivist",
             Author.schema
               ~ref_:(Author.ref Service_address.v)
               ~description:
                 "Where the Archivist listens. The Librarian reads a \
                  resource's bytes from it, as its service account."
               () );
           ("graph", Author.schema ~ref_:(Author.ref Graph_config.v) ());
           ("vectors", Author.schema ~ref_:(Author.ref Vectors_config.v) ());
           ("embedding", Author.schema ~ref_:(Author.ref Embedding_config.v) ());
           ( "matcher",
             Author.schema ~ref_:(Author.ref Librarian_engine_config.v) () );
           ( "gatherer",
             Author.schema ~ref_:(Author.ref Librarian_engine_config.v) () );
           ( "modelCatalogue",
             Author.schema
               ~description:
                 "The path of a model catalogue file: what each model of a \
                  provider can take, for the providers whose own APIs do not \
                  say (`google`, `openai`, `together`). A Librarian whose \
                  matcher or gatherer is of one of those providers refuses to \
                  start where the file cannot be read, and where it states \
                  nothing of that model. A Librarian with no such model does \
                  not read it."
               ~type_:[ String ] ~min_length:1 () );
           ( "gather",
             Author.schema ~description:"The bound on a gather."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "settleTimeoutMs",
                     Author.schema
                       ~description:
                         "How long one request waits for the Smelter, in \
                          milliseconds: for the text of a resource whose text \
                          is derived, and, in a gather around a resource, for \
                          its decision on the resource, before the request is \
                          answered without the text or the similar passages."
                       ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                       () );
                 ]
               ~required:[ "settleTimeoutMs" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "search",
             Author.schema ~description:"The bound on a search by meaning."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "semanticFloor",
                     Author.schema
                       ~description:
                         "The least similarity a hit by meaning must have."
                       ~type_:[ Number ] ~minimum:0. ~maximum:1. () );
                 ]
               ~required:[ "semanticFloor" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "port",
             Author.schema
               ~description:"The port the Librarian answers `/health` on."
               ~type_:[ Integer ] ~minimum:1. ~maximum:65535. () );
           ("logLevel", Author.schema ~ref_:(Author.ref Log_level.v) ());
           ("logFormat", Author.schema ~ref_:(Author.ref Log_format.v) ());
         ]
       ~required:
         [
           "kb";
           "gatewayUrl";
           "identity";
           "archivist";
           "graph";
           "vectors";
           "embedding";
           "matcher";
           "gatherer";
           "modelCatalogue";
           "gather";
           "search";
           "port";
           "logLevel";
           "logFormat";
         ]
       ~additional_properties:(Boolean_schema false) ())
