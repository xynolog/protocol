open Xynolog_protocol_schema

let v =
  Author.schema_file "weaver" "WeaverConfig"
    (Author.schema
       ~description:
         "Everything a Weaver reads at boot: nothing in it is defaulted by the \
          Weaver. The launcher writes it for the Weaver it starts, from the \
          knowledge base's stack documents, and the Weaver reads it from the \
          path its `--config` flag names (its image passes \
          `/etc/xynolog/weaver.json`). Whoever starts a Weaver another way \
          writes the same document: this schema is the contract, and a Weaver \
          needs no launcher. Started without `--config`, or with a path that \
          names no file, the Weaver refuses to start and says which. No secret \
          is a value here: the graph database's password is named by the \
          environment variable that holds it, and the Weaver's own service \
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
                 "The URL the Weaver reaches the gateway at: its route to the \
                  bus."
               ~type_:[ String ] ~min_length:1 () );
           ( "identity",
             Author.schema
               ~ref_:(Author.ref Service_identity.v)
               ~description:
                 "The issuer the Weaver's service account signs in at."
               () );
           ( "archivist",
             Author.schema
               ~ref_:(Author.ref Service_address.v)
               ~description:
                 "Where the Archivist listens. The Weaver reads the record by \
                  position from it, and a resource's annotations, as its \
                  service account."
               () );
           ("graph", Author.schema ~ref_:(Author.ref Graph_config.v) ());
           ("cursorsPath", Author.schema ~ref_:(Author.ref Cursors_path.v) ());
           ( "port",
             Author.schema
               ~description:"The port the Weaver answers `/health` on."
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
           "cursorsPath";
           "port";
           "logLevel";
           "logFormat";
         ]
       ~additional_properties:(Boolean_schema false) ())
