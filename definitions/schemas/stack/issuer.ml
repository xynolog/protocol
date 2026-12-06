open Xynolog_protocol_schema

let v =
  Author.schema_file "stack" "Issuer"
    (Author.schema ~title:"Issuer"
       ~description:
         "The issuer the launcher runs for the knowledge bases on a machine, \
          with a realm for each, and the database it keeps their realms in. It \
          belongs to no knowledge base, so its document is kept in the \
          launcher's state home, in `stack/issuer.yaml`, not in a knowledge \
          base's repository. A knowledge base trusts it by naming `shared`; \
          one trusting somebody else's issuer names it at `external`."
       ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Stack_api_version.v) () );
           ( "kind",
             Author.schema ~type_:[ String ] ~const:(String_literal "Issuer") ()
           );
           ("metadata", Author.schema ~ref_:(Author.ref Metadata.v) ());
           ( "spec",
             Author.schema
               ~description:
                 "The issuer, where it is published, and the database it keeps \
                  its realms in."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "type",
                     Author.schema
                       ~description:"The issuer's driver: `keycloak`."
                       ~type_:[ String ] ~min_length:1 () );
                   ("image", Author.schema ~ref_:(Author.ref Image.v) ());
                   ("resources", Author.schema ~ref_:(Author.ref Resources.v) ());
                   ( "port",
                     Author.schema
                       ~description:
                         "The port the issuer is published on, on this \
                          machine: the origin of every realm's `iss`, so the \
                          one number wherever the issuer is reached."
                       ~type_:[ Integer ] ~minimum:1. ~maximum:65535. () );
                   ( "database",
                     Author.schema
                       ~description:
                         "The database the issuer keeps its realms in."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "type",
                             Author.schema
                               ~description:"The database's driver: `postgres`."
                               ~type_:[ String ] ~min_length:1 () );
                           ( "name",
                             Author.schema
                               ~description:
                                 "The database the issuer keeps its realms in: \
                                  a lowercase PostgreSQL identifier, as \
                                  PostgreSQL itself names an unquoted one. On \
                                  a PostgreSQL the launcher runs, the launcher \
                                  creates it; on one somebody else runs \
                                  (`external`), it must already exist there."
                               ~type_:[ String ]
                               ~pattern:"^[a-z_][a-z0-9_]{0,62}$" () );
                           ( "user",
                             Author.schema
                               ~description:"The user the issuer signs in as."
                               ~type_:[ String ] ~min_length:1 () );
                           ("image", Author.schema ~ref_:(Author.ref Image.v) ());
                           ( "resources",
                             Author.schema ~ref_:(Author.ref Resources.v) () );
                           ( "port",
                             Author.schema
                               ~description:
                                 "The port a PostgreSQL the launcher runs is \
                                  published on, on this machine, where the \
                                  issuer reaches it. One somebody else runs is \
                                  reached at `external`."
                               ~type_:[ Integer ] ~minimum:1. ~maximum:65535. ()
                           );
                           ( "external",
                             Author.schema
                               ~description:"A database somebody else runs."
                               ~type_:[ Object ]
                               ~properties:
                                 [
                                   ( "host",
                                     Author.schema
                                       ~description:
                                         "A host name or address the issuer \
                                          can reach."
                                       ~type_:[ String ] ~min_length:1 () );
                                   ( "port",
                                     Author.schema
                                       ~description:"The port it listens on."
                                       ~type_:[ Integer ] ~minimum:1.
                                       ~maximum:65535. () );
                                   ( "password",
                                     Author.schema
                                       ~ref_:(Author.ref Secret_ref.v) () );
                                 ]
                               ~required:[ "host"; "port"; "password" ]
                               ~additional_properties:(Boolean_schema false) ()
                           );
                         ]
                       ~required:[ "type"; "name"; "user" ]
                       ~additional_properties:(Boolean_schema false)
                       ~all_of:
                         [
                           Author.schema ~ref_:(Author.ref Runner.v) ();
                           Author.schema
                             ~one_of:
                               [
                                 Author.schema ~required:[ "port" ]
                                   ~not_:
                                     (Author.schema ~required:[ "external" ] ())
                                   ();
                                 Author.schema ~required:[ "external" ]
                                   ~not_:(Author.schema ~required:[ "port" ] ())
                                   ();
                               ]
                             ();
                         ]
                       () );
                 ]
               ~required:[ "type"; "image"; "resources"; "port"; "database" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "apiVersion"; "kind"; "metadata"; "spec" ]
       ~additional_properties:(Boolean_schema false) ())
