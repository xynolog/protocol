open Xynolog_protocol_schema

let v =
  Author.schema_file "archivist" "ArchivistConfig"
    (Author.schema
       ~description:
         "Everything the Archivist reads at boot: nothing in it is defaulted \
          by the Archivist. The launcher writes it for the Archivist it \
          starts, from the knowledge base's stack documents, and the Archivist \
          reads it from the path its `--config` flag names (its image passes \
          `/etc/xynolog/archivist.json`). Started without `--config`, or with \
          a path that names no file, the Archivist refuses to start and says \
          which. No secret is a value here. What the knowledge base says of \
          itself is not here either: its name, its `site.domain` and its \
          `git.sync` are read from the committed `.xynolog/config.yaml` of the \
          tree at `root`. The Archivist's other inputs are the environment \
          variables definitions/tables/service_environment/variables.ml lists \
          for it. A document that is not this schema's is refused at boot, by \
          its first fault \
          (definitions/tables/service_environment/boot_refusals.ml's \
          `invalid`)."
       ~type_:[ Object ]
       ~properties:
         [
           ( "gatewayUrl",
             Author.schema
               ~description:
                 "The URL the Archivist reaches the gateway at: its only route \
                  to the bus."
               ~type_:[ String ] ~min_length:1 () );
           ( "identity",
             Author.schema
               ~ref_:(Author.ref Service_identity.v)
               ~description:
                 "The issuer the Archivist's service account signs in at, and \
                  whose tokens it admits callers of its HTTP surface by."
               () );
           ( "root",
             Author.schema
               ~description:
                 "The knowledge base's working tree: the directory holding \
                  `.xynolog/`. The event log, the content and the committed \
                  config are under it."
               ~type_:[ String ] ~min_length:1 () );
           ( "stateHome",
             Author.schema
               ~description:
                 "The state volume, this knowledge base's alone: the Archivist \
                  keeps the knowledge base's views and projections in it, at \
                  its top."
               ~type_:[ String ] ~min_length:1 () );
           ( "anchoredTextDir",
             Author.schema
               ~description:
                 "The anchored-text store, which only the Archivist mounts: \
                  the Smelter stores each entry in it over HTTP, and the \
                  Archivist serves it."
               ~type_:[ String ] ~min_length:1 () );
           ("engines", Author.schema ~ref_:(Author.ref Archivist_engines.v) ());
           ( "port",
             Author.schema
               ~description:
                 "The port the Archivist's HTTP surface answers on, `/health` \
                  included."
               ~type_:[ Integer ] ~minimum:1. ~maximum:65535. () );
           ( "skipRebuild",
             Author.schema
               ~description:
                 "Whether the Archivist serves the views it finds at boot \
                  instead of rebuilding them from the event log first."
               ~type_:[ Boolean ] () );
           ( "staging",
             Author.schema
               ~description:
                 "The bounds on how far the staging driver may run behind the \
                  working tree, in milliseconds. A knowledge base that does \
                  not sync git stages nothing, and reads neither."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "flushMs",
                     Author.schema
                       ~description:
                         "The quiet period after the last change before \
                          pending changes are staged."
                       ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                       () );
                   ( "maxWaitMs",
                     Author.schema
                       ~description:
                         "The longest a change waits to be staged while others \
                          keep arriving, measured from the oldest pending \
                          change."
                       ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                       () );
                 ]
               ~required:[ "flushMs"; "maxWaitMs" ]
               ~additional_properties:(Boolean_schema false) () );
           ("logLevel", Author.schema ~ref_:(Author.ref Log_level.v) ());
           ("logFormat", Author.schema ~ref_:(Author.ref Log_format.v) ());
         ]
       ~required:
         [
           "gatewayUrl";
           "identity";
           "root";
           "stateHome";
           "anchoredTextDir";
           "engines";
           "port";
           "skipRebuild";
           "staging";
           "logLevel";
           "logFormat";
         ]
       ~additional_properties:(Boolean_schema false) ())
