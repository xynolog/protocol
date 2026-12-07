open Xynolog_protocol_schema

let v =
  Author.schema_file "kb-identity" "ProjectConfig"
    (Author.schema ~title:"ProjectConfig"
       ~description:
         "A knowledge base's committed `.xynolog/config.yaml`: its name, \
          whether its changes are staged in git, and its permanent identity. A \
          deployment's documents never restate any of it."
       ~type_:[ Object ]
       ~properties:
         [
           ( "project",
             Author.schema ~description:"The knowledge base's name."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "name",
                     Author.schema
                       ~description:
                         "The knowledge base's name, which decides where its \
                          state is kept."
                       ~type_:[ String ] ~min_length:1 () );
                   ( "version",
                     Author.schema
                       ~description:
                         "A version the knowledge base's author gives it. \
                          Nothing changes it."
                       ~type_:[ String ] ~min_length:1 () );
                 ]
               ~required:[ "name" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "git",
             Author.schema
               ~description:"How the knowledge base's changes reach git."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "sync",
                     Author.schema
                       ~description:
                         "Whether changes to the working tree and the event \
                          log are staged in git as they are made."
                       ~type_:[ Boolean ] () );
                 ]
               ~required:[ "sync" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "site",
             Author.schema ~description:"The knowledge base's identity."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "domain",
                     Author.schema
                       ~description:
                         "The knowledge base's permanent identity, in \
                          did:web's colon-path form (`owner.github.io:repo`): \
                          stamped into every event it records, so never a \
                          machine's address and never changed. With no white \
                          space in it, which no DID holds \
                          (definitions/schemas/components/schemas/user_id.ml)."
                       ~type_:[ String ] ~min_length:1 ~pattern:"^\\S+$" () );
                   ( "siteName",
                     Author.schema
                       ~description:
                         "The name people see for the knowledge base."
                       ~type_:[ String ] ~min_length:1 () );
                 ]
               ~required:[ "domain"; "siteName" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "project"; "git"; "site" ]
       ~additional_properties:(Boolean_schema false) ())
