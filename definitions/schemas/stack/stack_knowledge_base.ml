open Xynolog_protocol_schema

let v =
  Author.schema_file "stack" "StackKnowledgeBase"
    (Author.schema ~title:"StackKnowledgeBase"
       ~description:
         "A knowledge base's record and the services that keep it: the \
          Gateway, the Dispatcher, the Archivist, and the broker between them. \
          They live and die with the knowledge base."
       ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Stack_api_version.v) () );
           ( "kind",
             Author.schema ~type_:[ String ]
               ~const:(String_literal "KnowledgeBase") () );
           ("metadata", Author.schema ~ref_:(Author.ref Metadata.v) ());
           ( "spec",
             Author.schema
               ~description:"The knowledge base's services, and how each runs."
               ~type_:[ Object ]
               ~properties:
                 [
                   ("logLevel", Author.schema ~ref_:(Author.ref Log_level.v) ());
                   ( "gateway",
                     Author.schema
                       ~description:
                         "The Gateway: where every client and every service \
                          reaches the knowledge base."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ("image", Author.schema ~ref_:(Author.ref Image.v) ());
                           ( "resources",
                             Author.schema ~ref_:(Author.ref Resources.v) () );
                           ( "port",
                             Author.schema
                               ~description:
                                 "The port the Gateway is published on."
                               ~type_:[ Integer ] ~minimum:1. ~maximum:65535. ()
                           );
                           ( "publicURL",
                             Author.schema
                               ~description:
                                 "Where clients reach the Gateway: the server \
                                  its API document names. A service of the \
                                  stack reaches it where the launcher places \
                                  it, on `port`."
                               ~type_:[ String ] ~min_length:1 () );
                         ]
                       ~required:[ "image"; "resources"; "port"; "publicURL" ]
                       ~additional_properties:(Boolean_schema false) () );
                   ( "dispatcher",
                     Author.schema
                       ~description:
                         "The Dispatcher: it hands queued jobs to workers."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ("image", Author.schema ~ref_:(Author.ref Image.v) ());
                           ( "resources",
                             Author.schema ~ref_:(Author.ref Resources.v) () );
                         ]
                       ~required:[ "image"; "resources" ]
                       ~additional_properties:(Boolean_schema false) () );
                   ( "archivist",
                     Author.schema
                       ~description:
                         "The Archivist: it keeps the knowledge base's record \
                          in its working tree."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ("image", Author.schema ~ref_:(Author.ref Image.v) ());
                           ( "resources",
                             Author.schema ~ref_:(Author.ref Resources.v) () );
                           ( "address",
                             Author.schema ~ref_:(Author.ref Host_port.v)
                               ~description:
                                 "Where the stack's services reach the \
                                  Archivist, when that is somewhere the \
                                  launcher cannot see. Absent, they reach it \
                                  where the launcher places it."
                               () );
                         ]
                       ~required:[ "image"; "resources" ]
                       ~additional_properties:(Boolean_schema false) () );
                   ( "messaging",
                     Author.schema
                       ~description:
                         "The broker the job queue and the signal plane share: \
                          the launcher's, run from `image`, or somebody \
                          else's, at `external`."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "jobs",
                             Author.schema
                               ~description:"The Dispatcher's queue."
                               ~type_:[ Object ]
                               ~properties:
                                 [
                                   ( "type",
                                     Author.schema
                                       ~description:
                                         "The queue's driver: `jetstream`."
                                       ~type_:[ String ] ~min_length:1 () );
                                 ]
                               ~required:[ "type" ]
                               ~additional_properties:(Boolean_schema false) ()
                           );
                           ( "signal",
                             Author.schema
                               ~description:"The Gateway's signal plane."
                               ~type_:[ Object ]
                               ~properties:
                                 [
                                   ( "type",
                                     Author.schema
                                       ~description:
                                         "`in-process`, one Gateway on its own \
                                          fabric, or `nats`, on the broker."
                                       ~type_:[ String ] ~min_length:1 () );
                                 ]
                               ~required:[ "type" ]
                               ~additional_properties:(Boolean_schema false) ()
                           );
                           ("image", Author.schema ~ref_:(Author.ref Image.v) ());
                           ( "resources",
                             Author.schema ~ref_:(Author.ref Resources.v) () );
                           ( "external",
                             Author.schema
                               ~description:
                                 "A broker somebody else runs, serving this \
                                  knowledge base alone: a second knowledge \
                                  base on it would share the job queue and, on \
                                  a `nats` signal plane, the frames and the \
                                  gateway's record of pending replies. The \
                                  launcher refuses to start a knowledge base \
                                  whose `servers` another knowledge base on \
                                  its machine names."
                               ~type_:[ Object ]
                               ~properties:
                                 [
                                   ( "servers",
                                     Author.schema
                                       ~description:
                                         "Where it listens: `host:port`."
                                       ~type_:[ String ] ~min_length:1 () );
                                   ( "user",
                                     Author.schema
                                       ~ref_:(Author.ref Secret_ref.v) () );
                                   ( "password",
                                     Author.schema
                                       ~ref_:(Author.ref Secret_ref.v) () );
                                 ]
                               ~required:[ "servers"; "user"; "password" ]
                               ~additional_properties:(Boolean_schema false) ()
                           );
                         ]
                       ~required:[ "jobs"; "signal" ]
                       ~additional_properties:(Boolean_schema false)
                       ~all_of:[ Author.schema ~ref_:(Author.ref Runner.v) () ]
                       () );
                   ( "issuer",
                     Author.schema
                       ~description:
                         "The issuer the knowledge base trusts: the one the \
                          launcher runs for the knowledge bases on a machine, \
                          at `shared`, with the knowledge base's own realm in \
                          it, or somebody else's, at `external`."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "shared",
                             Author.schema
                               ~description:
                                 "The issuer the launcher runs for the \
                                  knowledge bases on a machine (the state \
                                  home's Issuer document). The launcher \
                                  creates the knowledge base's realm in it."
                               ~type_:[ Object ]
                               ~properties:
                                 [
                                   ( "accessTokenLifespan",
                                     Author.schema
                                       ~description:
                                         "How long a token the realm mints \
                                          stays valid, in seconds: the window \
                                          in which a disabled account can \
                                          still act."
                                       ~type_:[ Integer ] ~minimum:1.
                                       ~maximum:9007199254740991. () );
                                 ]
                               ~required:[ "accessTokenLifespan" ]
                               ~additional_properties:(Boolean_schema false) ()
                           );
                           ( "external",
                             Author.schema
                               ~description:"An issuer somebody else runs."
                               ~type_:[ Object ]
                               ~properties:
                                 [
                                   ( "type",
                                     Author.schema
                                       ~description:"`oidc`, or `keycloak`."
                                       ~type_:[ String ] ~min_length:1 () );
                                   ( "url",
                                     Author.schema
                                       ~description:
                                         "The URL in its tokens' `iss` claim."
                                       ~type_:[ String ] ~min_length:1 () );
                                 ]
                               ~required:[ "type"; "url" ]
                               ~additional_properties:(Boolean_schema false) ()
                           );
                           ( "subjectClaim",
                             Author.schema
                               ~description:
                                 "The claim a person's DID is built from: \
                                  did:web:<site domain>:users:<its value>."
                               ~type_:[ String ] ~min_length:1 () );
                         ]
                       ~required:[ "subjectClaim" ]
                       ~additional_properties:(Boolean_schema false)
                       ~one_of:
                         [
                           Author.schema ~required:[ "shared" ] ();
                           Author.schema ~required:[ "external" ] ();
                         ]
                       () );
                 ]
               ~required:
                 [
                   "logLevel";
                   "gateway";
                   "dispatcher";
                   "archivist";
                   "messaging";
                   "issuer";
                 ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "apiVersion"; "kind"; "metadata"; "spec" ]
       ~additional_properties:(Boolean_schema false) ())
