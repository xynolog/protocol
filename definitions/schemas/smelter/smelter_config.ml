open Xynolog_protocol_schema

let v =
  Author.schema_file "smelter" "SmelterConfig"
    (Author.schema
       ~description:
         "Everything a Smelter reads at boot: nothing in it is defaulted by \
          the Smelter. Whoever starts a Smelter writes it, from the knowledge \
          base's stack documents, and the Smelter reads it from the path its \
          `--config` flag names. This schema is the contract, and a Smelter \
          needs no launcher. Started without `--config`, or with a path that \
          names no file, the Smelter refuses to start and says which. No \
          secret is a value here: an embedding provider's key is named by the \
          environment variable that holds it, and the Smelter's own service \
          account is `XYNOLOG_OIDC_CLIENT_ID` and `XYNOLOG_OIDC_CLIENT_SECRET` \
          in its environment. A document that is not this schema's is refused \
          at boot, by its first fault \
          (definitions/tables/service_environment/boot_refusals.ml's \
          `invalid`)."
       ~type_:[ Object ]
       ~properties:
         [
           ("kb", Author.schema ~ref_:(Author.ref Kb_identity.v) ());
           ( "gatewayUrl",
             Author.schema
               ~description:
                 "The URL the Smelter reaches the gateway at: its route to the \
                  bus."
               ~type_:[ String ] ~min_length:1 () );
           ( "identity",
             Author.schema
               ~ref_:(Author.ref Service_identity.v)
               ~description:
                 "The issuer the Smelter's service account signs in at."
               () );
           ( "archivist",
             Author.schema
               ~ref_:(Author.ref Service_address.v)
               ~description:
                 "Where the Archivist listens. The Smelter reads a resource's \
                  bytes from it, and keeps the anchored-text store there, as \
                  its service account."
               () );
           ("embedding", Author.schema ~ref_:(Author.ref Embedding_config.v) ());
           ("vectors", Author.schema ~ref_:(Author.ref Vectors_config.v) ());
           ("chunking", Author.schema ~ref_:(Author.ref Smelter_chunking.v) ());
           ( "pdfsAtOnce",
             Author.schema
               ~description:
                 "How many PDFs the Smelter works on at once. Each one under \
                  way holds its bytes, a page of a scan in pixels beside the \
                  OCR process reading it, and its text and vectors, so whoever \
                  starts a Smelter sizes this with the memory it gives it. \
                  Every other resource is indexed beside them."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ("cursorsPath", Author.schema ~ref_:(Author.ref Cursors_path.v) ());
           ( "port",
             Author.schema
               ~description:"The port the Smelter answers `/health` on."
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
           "embedding";
           "vectors";
           "chunking";
           "pdfsAtOnce";
           "cursorsPath";
           "port";
           "logLevel";
           "logFormat";
         ]
       ~additional_properties:(Boolean_schema false) ())
