open Xynolog_protocol_schema

let v =
  Author.schema_file "stack" "KnowledgeIndex"
    (Author.schema ~title:"KnowledgeIndex"
       ~description:
         "What a knowledge base's record is indexed into, and the services \
          that keep and read the indexes: the Weaver's graph, the Smelter's \
          vectors and anchored text, and the Librarian that answers from them. \
          Each can be rebuilt from the record."
       ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Stack_api_version.v) () );
           ( "kind",
             Author.schema ~type_:[ String ]
               ~const:(String_literal "KnowledgeIndex") () );
           ("metadata", Author.schema ~ref_:(Author.ref Metadata.v) ());
           ( "spec",
             Author.schema
               ~description:
                 "The indexes, the services that keep and read them, and the \
                  knowledge base they index."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "knowledgeBase",
                     Author.schema
                       ~description:
                         "The name of the KnowledgeBase document whose record \
                          this indexes."
                       ~type_:[ String ]
                       ~pattern:"^[a-z0-9]([-a-z0-9]*[a-z0-9])?$" () );
                   ("logLevel", Author.schema ~ref_:(Author.ref Log_level.v) ());
                   ( "graph",
                     Author.schema
                       ~description:
                         "The graph store the Weaver writes and the Librarian \
                          reads. The knowledge base's graph is in the database \
                          its DID names \
                          (definitions/tables/graph/database_cases.ml): a \
                          Neo4j the launcher runs makes it when it first \
                          starts, and one somebody else runs must already hold \
                          it."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "type",
                             Author.schema
                               ~description:"The graph store's driver: `neo4j`."
                               ~type_:[ String ] ~min_length:1 () );
                           ( "username",
                             Author.schema
                               ~description:
                                 "The user the services sign in to the store \
                                  as."
                               ~type_:[ String ] ~min_length:1 () );
                           ("image", Author.schema ~ref_:(Author.ref Image.v) ());
                           ( "resources",
                             Author.schema ~ref_:(Author.ref Resources.v) () );
                           ( "external",
                             Author.schema
                               ~description:"A graph store somebody else runs."
                               ~type_:[ Object ]
                               ~properties:
                                 [
                                   ( "uri",
                                     Author.schema
                                       ~description:
                                         "Where it listens: `bolt://host:port`."
                                       ~type_:[ String ] ~min_length:1 () );
                                   ( "password",
                                     Author.schema
                                       ~ref_:(Author.ref Secret_ref.v) () );
                                 ]
                               ~required:[ "uri"; "password" ]
                               ~additional_properties:(Boolean_schema false) ()
                           );
                         ]
                       ~required:[ "type"; "username" ]
                       ~additional_properties:(Boolean_schema false)
                       ~all_of:[ Author.schema ~ref_:(Author.ref Runner.v) () ]
                       () );
                   ( "vectors",
                     Author.schema
                       ~description:
                         "The vector store the Smelter writes and the \
                          Librarian reads: the one the launcher runs for the \
                          knowledge bases on a machine, at `shared`; one of \
                          the knowledge base's own the launcher runs, from \
                          `image` with `resources`; or somebody else's, at \
                          `external`. Exactly one of the three."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "type",
                             Author.schema
                               ~description:
                                 "The vector store's driver: `qdrant`."
                               ~type_:[ String ] ~min_length:1 () );
                           ( "shared",
                             Author.schema
                               ~description:
                                 "The vector store the launcher runs for the \
                                  knowledge bases on a machine (the state \
                                  home's VectorStore document). Each knowledge \
                                  base keeps its index in collections of its \
                                  own there, so nothing is said of it here."
                               ~type_:[ Object ] ~properties:[]
                               ~additional_properties:(Boolean_schema false) ()
                           );
                           ("image", Author.schema ~ref_:(Author.ref Image.v) ());
                           ( "resources",
                             Author.schema ~ref_:(Author.ref Resources.v) () );
                           ( "external",
                             Author.schema
                               ~description:
                                 "A vector store somebody else runs, with the \
                                  token each service presents to it: the \
                                  Smelter's may make, write and delete this \
                                  knowledge base's collections, and the \
                                  Librarian's may read them."
                               ~type_:[ Object ]
                               ~properties:
                                 [
                                   ( "host",
                                     Author.schema
                                       ~description:
                                         "A host name or address the stack's \
                                          containers can reach."
                                       ~type_:[ String ] ~min_length:1 () );
                                   ( "port",
                                     Author.schema
                                       ~description:
                                         "The port its REST API listens on."
                                       ~type_:[ Integer ] ~minimum:1.
                                       ~maximum:65535. () );
                                   ( "smelterToken",
                                     Author.schema
                                       ~ref_:(Author.ref Secret_ref.v) () );
                                   ( "librarianToken",
                                     Author.schema
                                       ~ref_:(Author.ref Secret_ref.v) () );
                                 ]
                               ~required:
                                 [
                                   "host";
                                   "port";
                                   "smelterToken";
                                   "librarianToken";
                                 ]
                               ~additional_properties:(Boolean_schema false) ()
                           );
                         ]
                       ~required:[ "type" ]
                       ~additional_properties:(Boolean_schema false)
                       ~one_of:
                         [
                           Author.schema ~required:[ "shared" ]
                             ~not_:
                               (Author.schema
                                  ~any_of:
                                    [
                                      Author.schema ~required:[ "image" ] ();
                                      Author.schema ~required:[ "resources" ] ();
                                      Author.schema ~required:[ "external" ] ();
                                    ]
                                  ())
                             ();
                           Author.schema ~required:[ "image"; "resources" ]
                             ~not_:
                               (Author.schema
                                  ~any_of:
                                    [
                                      Author.schema ~required:[ "shared" ] ();
                                      Author.schema ~required:[ "external" ] ();
                                    ]
                                  ())
                             ();
                           Author.schema ~required:[ "external" ]
                             ~not_:
                               (Author.schema
                                  ~any_of:
                                    [
                                      Author.schema ~required:[ "shared" ] ();
                                      Author.schema ~required:[ "image" ] ();
                                      Author.schema ~required:[ "resources" ] ();
                                    ]
                                  ())
                             ();
                         ]
                       () );
                   ( "embedding",
                     Author.schema
                       ~description:
                         "The model that turns text into vectors. Vectors made \
                          by one model are not comparable with another's, so \
                          the model is the index's."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "type",
                             Author.schema
                               ~description:
                                 "Who serves the model: `ollama`, or `voyage`."
                               ~type_:[ String ] ~min_length:1 () );
                           ( "model",
                             Author.schema
                               ~description:
                                 "The model, as its provider names it."
                               ~type_:[ String ] ~min_length:1 () );
                           ( "chunking",
                             Author.schema
                               ~description:
                                 "How a text is cut before it is embedded."
                               ~type_:[ Object ]
                               ~properties:
                                 [
                                   ( "chunkSize",
                                     Author.schema
                                       ~description:"The size of a piece."
                                       ~type_:[ Integer ] ~minimum:1.
                                       ~maximum:9007199254740991. () );
                                   ( "overlap",
                                     Author.schema
                                       ~description:
                                         "How much of one piece the next \
                                          repeats."
                                       ~type_:[ Integer ] ~minimum:0.
                                       ~maximum:9007199254740991. () );
                                 ]
                               ~required:[ "chunkSize"; "overlap" ]
                               ~additional_properties:(Boolean_schema false) ()
                           );
                           ( "endpoint",
                             Author.schema
                               ~description:
                                 "Where the provider's API is reached. The \
                                  shared Ollama is stated by no endpoint."
                               ~type_:[ String ] ~min_length:1 () );
                           ( "apiKey",
                             Author.schema ~ref_:(Author.ref Secret_ref.v) () );
                         ]
                       ~required:[ "type"; "model"; "chunking" ]
                       ~additional_properties:(Boolean_schema false) () );
                   ( "librarian",
                     Author.schema
                       ~description:
                         "The Librarian: it answers gathers and searches from \
                          the indexes."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ("image", Author.schema ~ref_:(Author.ref Image.v) ());
                           ( "resources",
                             Author.schema ~ref_:(Author.ref Resources.v) () );
                           ( "gather",
                             Author.schema ~description:"How a gather waits."
                               ~type_:[ Object ]
                               ~properties:
                                 [
                                   ( "settleTimeoutMs",
                                     Author.schema
                                       ~description:
                                         "How long a gather waits for the \
                                          Smelter to settle a resource, in \
                                          milliseconds."
                                       ~type_:[ Integer ] ~minimum:1.
                                       ~maximum:9007199254740991. () );
                                 ]
                               ~required:[ "settleTimeoutMs" ]
                               ~additional_properties:(Boolean_schema false) ()
                           );
                           ( "search",
                             Author.schema
                               ~description:"What a search by meaning keeps."
                               ~type_:[ Object ]
                               ~properties:
                                 [
                                   ( "semanticFloor",
                                     Author.schema
                                       ~description:
                                         "The least similarity a hit by \
                                          meaning must have."
                                       ~type_:[ Number ] ~minimum:0. ~maximum:1.
                                       () );
                                 ]
                               ~required:[ "semanticFloor" ]
                               ~additional_properties:(Boolean_schema false) ()
                           );
                         ]
                       ~required:[ "image"; "resources"; "gather"; "search" ]
                       ~additional_properties:(Boolean_schema false) () );
                   ( "smelter",
                     Author.schema
                       ~description:
                         "The Smelter: it writes the vectors and the anchored \
                          text."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ("image", Author.schema ~ref_:(Author.ref Image.v) ());
                           ( "resources",
                             Author.schema ~ref_:(Author.ref Resources.v) () );
                           ( "pdfsAtOnce",
                             Author.schema
                               ~description:
                                 "How many PDFs it works on at once. A page of \
                                  a scan held for OCR is large; one for each \
                                  2G of its memory is a reading of what fits."
                               ~type_:[ Integer ] ~minimum:1.
                               ~maximum:9007199254740991. () );
                         ]
                       ~required:[ "image"; "resources"; "pdfsAtOnce" ]
                       ~additional_properties:(Boolean_schema false) () );
                   ( "weaver",
                     Author.schema
                       ~description:"The Weaver: it writes the graph."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ("image", Author.schema ~ref_:(Author.ref Image.v) ());
                           ( "resources",
                             Author.schema ~ref_:(Author.ref Resources.v) () );
                         ]
                       ~required:[ "image"; "resources" ]
                       ~additional_properties:(Boolean_schema false) () );
                 ]
               ~required:
                 [
                   "knowledgeBase";
                   "logLevel";
                   "graph";
                   "vectors";
                   "embedding";
                   "librarian";
                   "smelter";
                   "weaver";
                 ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "apiVersion"; "kind"; "metadata"; "spec" ]
       ~additional_properties:(Boolean_schema false) ())
