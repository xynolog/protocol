open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Stack_cases

let v =
  Author.table "stack" "cases" ~stamp
    {
      comment =
        "What the launcher's documents are held to: a knowledge base's, the \
         stack's kinds (KnowledgeBase, KnowledgeIndex, Inference) and the \
         project file `.xynolog/config.yaml` (ProjectConfig, in \
         ../kb-identity); and the shared ones, the Browser's (Browser), the \
         workers' (WorkerPool), the issuer's (Issuer) and the vector store's \
         (VectorStore), which belong to no knowledge base. Each case names the \
         schema it is read against and gives the document: `document`, YAML \
         text, where YAML's own reading is the point or no fixture holds the \
         kind; or `base`, a file of the launcher's fixtures (its fixture \
         knowledge base, and the state home's documents beside it), with \
         `patch`, a JSON merge patch (RFC 7396) applied to it. `verdict` is \
         `accepted`, or `refused` with `at`, the JSON pointer of the value \
         refused, and `reason`: `unknown-field`, a field the schema does not \
         name; `missing-required`; `wrong-type`; `not-allowed`, a value of the \
         right type the schema refuses (a constant, a list, a pattern, a \
         bound); or `exactly-one`, one of the ways to say a thing given more \
         than one or none. A runner reads each case against the schema it \
         names, and fails on a verdict, `at` or `reason` other than the \
         case's. A schema with no refused case is held to nothing.";
      cases =
        [
          Patch_accepted
            {
              why = "the fixture's KnowledgeBase, as it is";
              schema = Stack_knowledge_base;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/knowledge-base.yaml";
              patch = `Assoc [];
            };
          Patch_accepted
            {
              why = "a broker and an issuer somebody else runs";
              schema = Stack_knowledge_base;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/knowledge-base.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "messaging",
                            `Assoc
                              [
                                ("signal", `Assoc [ ("type", `String "nats") ]);
                                ("image", `Null);
                                ("resources", `Null);
                                ( "external",
                                  `Assoc
                                    [
                                      ( "servers",
                                        `String "broker.example.com:4222" );
                                      ( "user",
                                        `Assoc
                                          [ ("fromEnv", `String "NATS_USER") ]
                                      );
                                      ( "password",
                                        `Assoc
                                          [
                                            ("fromEnv", `String "NATS_PASSWORD");
                                          ] );
                                    ] );
                              ] );
                          ( "issuer",
                            `Assoc
                              [
                                ("shared", `Null);
                                ( "external",
                                  `Assoc
                                    [
                                      ("type", `String "oidc");
                                      ( "url",
                                        `String "https://login.example.com" );
                                    ] );
                              ] );
                        ] );
                  ];
            };
          Patch_refused
            {
              why = "a misspelled field beside the right one";
              schema = Stack_knowledge_base;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/knowledge-base.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "gateway",
                            `Assoc
                              [
                                ( "imgae",
                                  `String
                                    "ghcr.io/xynolog/xynolog-gateway:latest" );
                              ] );
                        ] );
                  ];
              at = "/spec/gateway/imgae";
              reason = Unknown_field;
            };
          Document_refused
            {
              why = "a field the document's top does not have";
              schema = Worker_pool;
              document =
                "apiVersion: xynolog.org/v1alpha1\n\
                 kind: WorkerPool\n\
                 metadata:\n\
                \  name: workers\n\
                 spec:\n\
                \  logLevel: info\n\
                \  worker:\n\
                \    image: ghcr.io/xynolog/xynolog-worker:latest\n\
                \    resources:\n\
                \      limits:\n\
                \        memory: 2G\n\
                 status:\n\
                \  ready: true\n";
              at = "/status";
              reason = Unknown_field;
            };
          Patch_refused
            {
              why = "a port written as text";
              schema = Stack_knowledge_base;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/knowledge-base.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [ ("gateway", `Assoc [ ("port", `String "4000") ]) ] );
                  ];
              at = "/spec/gateway/port";
              reason = Wrong_type;
            };
          Patch_refused
            {
              why =
                "a service with no image: the document names every image it \
                 runs";
              schema = Stack_knowledge_base;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/knowledge-base.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc [ ("dispatcher", `Assoc [ ("image", `Null) ]) ] );
                  ];
              at = "/spec/dispatcher/image";
              reason = Missing_required;
            };
          Document_refused
            {
              why =
                "a service with no memory ceiling: the document states every \
                 one";
              schema = Worker_pool;
              document =
                "apiVersion: xynolog.org/v1alpha1\n\
                 kind: WorkerPool\n\
                 metadata:\n\
                \  name: workers\n\
                 spec:\n\
                \  logLevel: info\n\
                \  worker:\n\
                \    image: ghcr.io/xynolog/xynolog-worker:latest\n\
                \    resources:\n\
                \      limits: {}\n";
              at = "/spec/worker/resources/limits/memory";
              reason = Missing_required;
            };
          Patch_refused
            {
              why = "a memory ceiling in another unit";
              schema = Knowledge_index;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/index.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "smelter",
                            `Assoc
                              [
                                ( "resources",
                                  `Assoc
                                    [
                                      ( "limits",
                                        `Assoc [ ("memory", `String "8GB") ] );
                                    ] );
                              ] );
                        ] );
                  ];
              at = "/spec/smelter/resources/limits/memory";
              reason = Not_allowed;
            };
          Patch_refused
            {
              why = "another version of the kinds";
              schema = Issuer;
              base = "cli/internal/launcher/testdata/issuer.yaml";
              patch = `Assoc [ ("apiVersion", `String "xynolog.org/v1beta1") ];
              at = "/apiVersion";
              reason = Not_allowed;
            };
          Patch_refused
            {
              why = "a document of another kind";
              schema = Stack_knowledge_base;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/knowledge-base.yaml";
              patch = `Assoc [ ("kind", `String "KnowledgeIndex") ];
              at = "/kind";
              reason = Not_allowed;
            };
          Document_refused
            {
              why = "a name Kubernetes refuses";
              schema = Worker_pool;
              document =
                "apiVersion: xynolog.org/v1alpha1\n\
                 kind: WorkerPool\n\
                 metadata:\n\
                \  name: Workers\n\
                 spec:\n\
                \  logLevel: info\n\
                \  worker:\n\
                \    image: ghcr.io/xynolog/xynolog-worker:latest\n\
                \    resources:\n\
                \      limits:\n\
                \        memory: 2G\n";
              at = "/metadata/name";
              reason = Not_allowed;
            };
          Patch_refused
            {
              why = "a broker the launcher runs and somebody else's at once";
              schema = Stack_knowledge_base;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/knowledge-base.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "messaging",
                            `Assoc
                              [
                                ( "external",
                                  `Assoc
                                    [
                                      ( "servers",
                                        `String "broker.example.com:4222" );
                                      ( "user",
                                        `Assoc
                                          [ ("fromEnv", `String "NATS_USER") ]
                                      );
                                      ( "password",
                                        `Assoc
                                          [
                                            ("fromEnv", `String "NATS_PASSWORD");
                                          ] );
                                    ] );
                              ] );
                        ] );
                  ];
              at = "/spec/messaging";
              reason = Exactly_one;
            };
          Patch_refused
            {
              why = "somebody else's broker, with an image left behind";
              schema = Stack_knowledge_base;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/knowledge-base.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "messaging",
                            `Assoc
                              [
                                ("resources", `Null);
                                ( "external",
                                  `Assoc
                                    [
                                      ( "servers",
                                        `String "broker.example.com:4222" );
                                      ( "user",
                                        `Assoc
                                          [ ("fromEnv", `String "NATS_USER") ]
                                      );
                                      ( "password",
                                        `Assoc
                                          [
                                            ("fromEnv", `String "NATS_PASSWORD");
                                          ] );
                                    ] );
                              ] );
                        ] );
                  ];
              at = "/spec/messaging";
              reason = Exactly_one;
            };
          Patch_refused
            {
              why = "a graph store nobody runs";
              schema = Knowledge_index;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/index.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "graph",
                            `Assoc [ ("image", `Null); ("resources", `Null) ] );
                        ] );
                  ];
              at = "/spec/graph";
              reason = Exactly_one;
            };
          Patch_refused
            {
              why = "the shared issuer and somebody else's at once";
              schema = Stack_knowledge_base;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/knowledge-base.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "issuer",
                            `Assoc
                              [
                                ( "external",
                                  `Assoc
                                    [
                                      ("type", `String "oidc");
                                      ( "url",
                                        `String "https://login.example.com" );
                                    ] );
                              ] );
                        ] );
                  ];
              at = "/spec/issuer";
              reason = Exactly_one;
            };
          Patch_refused
            {
              why = "an issuer named neither shared nor somebody else's";
              schema = Stack_knowledge_base;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/knowledge-base.yaml";
              patch =
                `Assoc
                  [
                    ("spec", `Assoc [ ("issuer", `Assoc [ ("shared", `Null) ]) ]);
                  ];
              at = "/spec/issuer";
              reason = Exactly_one;
            };
          Patch_refused
            {
              why =
                "an Issuer document named from the knowledge base, which the \
                 machine's state home now holds";
              schema = Stack_knowledge_base;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/knowledge-base.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [ ("issuer", `Assoc [ ("ref", `String "issuer") ]) ] );
                  ];
              at = "/spec/issuer/ref";
              reason = Unknown_field;
            };
          Patch_refused
            {
              why =
                "the shared issuer with no lifespan for the knowledge base's \
                 realm";
              schema = Stack_knowledge_base;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/knowledge-base.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "issuer",
                            `Assoc
                              [
                                ( "shared",
                                  `Assoc [ ("accessTokenLifespan", `Null) ] );
                              ] );
                        ] );
                  ];
              at = "/spec/issuer/shared/accessTokenLifespan";
              reason = Missing_required;
            };
          Patch_accepted
            {
              why = "graph and vector stores somebody else runs";
              schema = Knowledge_index;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/index.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "graph",
                            `Assoc
                              [
                                ("image", `Null);
                                ("resources", `Null);
                                ( "external",
                                  `Assoc
                                    [
                                      ( "uri",
                                        `String "bolt://graph.example.com:7687"
                                      );
                                      ( "password",
                                        `Assoc
                                          [
                                            ("fromEnv", `String "NEO4J_PASSWORD");
                                          ] );
                                    ] );
                              ] );
                          ( "vectors",
                            `Assoc
                              [
                                ("shared", `Null);
                                ( "external",
                                  `Assoc
                                    [
                                      ("host", `String "vectors.example.com");
                                      ("port", `Int 6333);
                                      ( "smelterToken",
                                        `Assoc
                                          [
                                            ( "fromEnv",
                                              `String "VECTORS_SMELTER_TOKEN" );
                                          ] );
                                      ( "librarianToken",
                                        `Assoc
                                          [
                                            ( "fromEnv",
                                              `String "VECTORS_LIBRARIAN_TOKEN"
                                            );
                                          ] );
                                    ] );
                              ] );
                        ] );
                  ];
            };
          Patch_refused
            {
              why =
                "a graph store somebody else runs, at an address whose scheme \
                 picks no connection";
              schema = Knowledge_index;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/index.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "graph",
                            `Assoc
                              [
                                ("image", `Null);
                                ("resources", `Null);
                                ( "external",
                                  `Assoc
                                    [
                                      ( "uri",
                                        `String "neo4j://graph.example.com:7687"
                                      );
                                      ( "password",
                                        `Assoc
                                          [
                                            ("fromEnv", `String "NEO4J_PASSWORD");
                                          ] );
                                    ] );
                              ] );
                        ] );
                  ];
              at = "/spec/graph/external/uri";
              reason = Not_allowed;
            };
          Patch_refused
            {
              why =
                "a vector store somebody else runs, with no token for the \
                 Librarian";
              schema = Knowledge_index;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/index.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "vectors",
                            `Assoc
                              [
                                ("shared", `Null);
                                ( "external",
                                  `Assoc
                                    [
                                      ("host", `String "vectors.example.com");
                                      ("port", `Int 6333);
                                      ( "smelterToken",
                                        `Assoc
                                          [
                                            ( "fromEnv",
                                              `String "VECTORS_SMELTER_TOKEN" );
                                          ] );
                                    ] );
                              ] );
                        ] );
                  ];
              at = "/spec/vectors/external/librarianToken";
              reason = Missing_required;
            };
          Patch_accepted
            {
              why =
                "a vector store of the knowledge base's own, which the \
                 launcher runs";
              schema = Knowledge_index;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/index.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "vectors",
                            `Assoc
                              [
                                ("shared", `Null);
                                ( "image",
                                  `String
                                    "qdrant/qdrant:v1.19.1@sha256:12364fe851b9f17356fc88189fc06d1b521262e04659ec7345975b00c9246a10"
                                );
                                ( "resources",
                                  `Assoc
                                    [
                                      ( "limits",
                                        `Assoc [ ("memory", `String "1G") ] );
                                    ] );
                              ] );
                        ] );
                  ];
            };
          Patch_refused
            {
              why =
                "the shared vector store and one of the knowledge base's own \
                 at once";
              schema = Knowledge_index;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/index.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "vectors",
                            `Assoc
                              [
                                ( "image",
                                  `String
                                    "qdrant/qdrant:v1.19.1@sha256:12364fe851b9f17356fc88189fc06d1b521262e04659ec7345975b00c9246a10"
                                );
                                ( "resources",
                                  `Assoc
                                    [
                                      ( "limits",
                                        `Assoc [ ("memory", `String "1G") ] );
                                    ] );
                              ] );
                        ] );
                  ];
              at = "/spec/vectors";
              reason = Exactly_one;
            };
          Patch_refused
            {
              why = "the shared vector store and somebody else's at once";
              schema = Knowledge_index;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/index.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "vectors",
                            `Assoc
                              [
                                ( "external",
                                  `Assoc
                                    [
                                      ("host", `String "vectors.example.com");
                                      ("port", `Int 6333);
                                      ( "smelterToken",
                                        `Assoc
                                          [
                                            ( "fromEnv",
                                              `String "VECTORS_SMELTER_TOKEN" );
                                          ] );
                                      ( "librarianToken",
                                        `Assoc
                                          [
                                            ( "fromEnv",
                                              `String "VECTORS_LIBRARIAN_TOKEN"
                                            );
                                          ] );
                                    ] );
                              ] );
                        ] );
                  ];
              at = "/spec/vectors";
              reason = Exactly_one;
            };
          Patch_refused
            {
              why =
                "a vector store named neither shared, nor the knowledge base's \
                 own, nor somebody else's";
              schema = Knowledge_index;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/index.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc [ ("vectors", `Assoc [ ("shared", `Null) ]) ] );
                  ];
              at = "/spec/vectors";
              reason = Exactly_one;
            };
          Patch_refused
            {
              why =
                "a vector store of the knowledge base's own with no memory \
                 ceiling";
              schema = Knowledge_index;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/index.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "vectors",
                            `Assoc
                              [
                                ("shared", `Null);
                                ( "image",
                                  `String
                                    "qdrant/qdrant:v1.19.1@sha256:12364fe851b9f17356fc88189fc06d1b521262e04659ec7345975b00c9246a10"
                                );
                              ] );
                        ] );
                  ];
              at = "/spec/vectors";
              reason = Exactly_one;
            };
          Patch_refused
            {
              why =
                "the shared vector store with a port, which is the machine's \
                 VectorStore document's to say";
              schema = Knowledge_index;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/index.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "vectors",
                            `Assoc
                              [ ("shared", `Assoc [ ("port", `Int 6330) ]) ] );
                        ] );
                  ];
              at = "/spec/vectors/shared/port";
              reason = Unknown_field;
            };
          Patch_accepted
            {
              why = "the fixture's VectorStore, as it is";
              schema = Vector_store;
              base = "cli/internal/launcher/testdata/vectors.yaml";
              patch = `Assoc [];
            };
          Patch_refused
            {
              why = "another version of the kinds";
              schema = Vector_store;
              base = "cli/internal/launcher/testdata/vectors.yaml";
              patch = `Assoc [ ("apiVersion", `String "xynolog.org/v1beta1") ];
              at = "/apiVersion";
              reason = Not_allowed;
            };
          Patch_refused
            {
              why = "a VectorStore with no type";
              schema = Vector_store;
              base = "cli/internal/launcher/testdata/vectors.yaml";
              patch = `Assoc [ ("spec", `Assoc [ ("type", `Null) ]) ];
              at = "/spec/type";
              reason = Missing_required;
            };
          Patch_refused
            {
              why = "a VectorStore with no image";
              schema = Vector_store;
              base = "cli/internal/launcher/testdata/vectors.yaml";
              patch = `Assoc [ ("spec", `Assoc [ ("image", `Null) ]) ];
              at = "/spec/image";
              reason = Missing_required;
            };
          Patch_refused
            {
              why = "a VectorStore with no resources";
              schema = Vector_store;
              base = "cli/internal/launcher/testdata/vectors.yaml";
              patch = `Assoc [ ("spec", `Assoc [ ("resources", `Null) ]) ];
              at = "/spec/resources";
              reason = Missing_required;
            };
          Patch_refused
            {
              why = "a VectorStore published on no port";
              schema = Vector_store;
              base = "cli/internal/launcher/testdata/vectors.yaml";
              patch = `Assoc [ ("spec", `Assoc [ ("port", `Null) ]) ];
              at = "/spec/port";
              reason = Missing_required;
            };
          Patch_refused
            {
              why =
                "a VectorStore somebody else runs, which a knowledge base \
                 names at its own `external`";
              schema = Vector_store;
              base = "cli/internal/launcher/testdata/vectors.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "external",
                            `Assoc
                              [
                                ("host", `String "vectors.example.com");
                                ("port", `Int 6333);
                              ] );
                        ] );
                  ];
              at = "/spec/external";
              reason = Unknown_field;
            };
          Patch_refused
            {
              why = "a similarity above one";
              schema = Knowledge_index;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/index.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "librarian",
                            `Assoc
                              [
                                ( "search",
                                  `Assoc [ ("semanticFloor", `Float 1.5) ] );
                              ] );
                        ] );
                  ];
              at = "/spec/librarian/search/semanticFloor";
              reason = Not_allowed;
            };
          Patch_refused
            {
              why = "a Smelter that works on no PDF at once";
              schema = Knowledge_index;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/index.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc [ ("smelter", `Assoc [ ("pdfsAtOnce", `Int 0) ]) ]
                    );
                  ];
              at = "/spec/smelter/pdfsAtOnce";
              reason = Not_allowed;
            };
          Patch_refused
            {
              why =
                "a database name that is no lowercase identifier: PostgreSQL \
                 would fold it, and the issuer would ask for another";
              schema = Issuer;
              base = "cli/internal/launcher/testdata/issuer.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ("database", `Assoc [ ("name", `String "Keycloak") ]);
                        ] );
                  ];
              at = "/spec/database/name";
              reason = Not_allowed;
            };
          Patch_refused
            {
              why = "a database the launcher runs and somebody else's at once";
              schema = Issuer;
              base = "cli/internal/launcher/testdata/issuer.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "database",
                            `Assoc
                              [
                                ( "external",
                                  `Assoc
                                    [
                                      ("host", `String "db.example.com");
                                      ("port", `Int 5432);
                                      ( "password",
                                        `Assoc
                                          [
                                            ( "fromEnv",
                                              `String "POSTGRES_PASSWORD" );
                                          ] );
                                    ] );
                              ] );
                        ] );
                  ];
              at = "/spec/database";
              reason = Exactly_one;
            };
          Patch_accepted
            {
              why = "the fixture's Issuer, as it is";
              schema = Issuer;
              base = "cli/internal/launcher/testdata/issuer.yaml";
              patch = `Assoc [];
            };
          Patch_accepted
            {
              why = "an Issuer whose database somebody else runs";
              schema = Issuer;
              base = "cli/internal/launcher/testdata/issuer.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "database",
                            `Assoc
                              [
                                ("image", `Null);
                                ("resources", `Null);
                                ("port", `Null);
                                ( "external",
                                  `Assoc
                                    [
                                      ("host", `String "db.example.com");
                                      ("port", `Int 5432);
                                      ( "password",
                                        `Assoc
                                          [
                                            ( "fromEnv",
                                              `String "POSTGRES_PASSWORD" );
                                          ] );
                                    ] );
                              ] );
                        ] );
                  ];
            };
          Patch_refused
            {
              why = "an Issuer with no type";
              schema = Issuer;
              base = "cli/internal/launcher/testdata/issuer.yaml";
              patch = `Assoc [ ("spec", `Assoc [ ("type", `Null) ]) ];
              at = "/spec/type";
              reason = Missing_required;
            };
          Patch_refused
            {
              why = "an Issuer with no image";
              schema = Issuer;
              base = "cli/internal/launcher/testdata/issuer.yaml";
              patch = `Assoc [ ("spec", `Assoc [ ("image", `Null) ]) ];
              at = "/spec/image";
              reason = Missing_required;
            };
          Patch_refused
            {
              why = "an Issuer with no resources";
              schema = Issuer;
              base = "cli/internal/launcher/testdata/issuer.yaml";
              patch = `Assoc [ ("spec", `Assoc [ ("resources", `Null) ]) ];
              at = "/spec/resources";
              reason = Missing_required;
            };
          Patch_refused
            {
              why = "an Issuer published on no port";
              schema = Issuer;
              base = "cli/internal/launcher/testdata/issuer.yaml";
              patch = `Assoc [ ("spec", `Assoc [ ("port", `Null) ]) ];
              at = "/spec/port";
              reason = Missing_required;
            };
          Patch_refused
            {
              why = "an Issuer with no database";
              schema = Issuer;
              base = "cli/internal/launcher/testdata/issuer.yaml";
              patch = `Assoc [ ("spec", `Assoc [ ("database", `Null) ]) ];
              at = "/spec/database";
              reason = Missing_required;
            };
          Patch_refused
            {
              why =
                "an Issuer naming a realm's lifespan, which is each knowledge \
                 base's to name";
              schema = Issuer;
              base = "cli/internal/launcher/testdata/issuer.yaml";
              patch =
                `Assoc
                  [ ("spec", `Assoc [ ("accessTokenLifespan", `Int 300) ]) ];
              at = "/spec/accessTokenLifespan";
              reason = Unknown_field;
            };
          Patch_refused
            {
              why =
                "a database the launcher runs, published on no port the issuer \
                 could reach";
              schema = Issuer;
              base = "cli/internal/launcher/testdata/issuer.yaml";
              patch =
                `Assoc
                  [
                    ("spec", `Assoc [ ("database", `Assoc [ ("port", `Null) ]) ]);
                  ];
              at = "/spec/database";
              reason = Exactly_one;
            };
          Patch_refused
            {
              why =
                "somebody else's database with a port of the launcher's left \
                 behind";
              schema = Issuer;
              base = "cli/internal/launcher/testdata/issuer.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "database",
                            `Assoc
                              [
                                ("image", `Null);
                                ("resources", `Null);
                                ( "external",
                                  `Assoc
                                    [
                                      ("host", `String "db.example.com");
                                      ("port", `Int 5432);
                                      ( "password",
                                        `Assoc
                                          [
                                            ( "fromEnv",
                                              `String "POSTGRES_PASSWORD" );
                                          ] );
                                    ] );
                              ] );
                        ] );
                  ];
              at = "/spec/database";
              reason = Exactly_one;
            };
          Patch_accepted
            {
              why = "the fixture's Inference for Anthropic, as it is";
              schema = Inference;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/inference/anthropic.yaml";
              patch = `Assoc [];
            };
          Patch_refused
            {
              why = "a provider no engine can name";
              schema = Inference;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/inference/anthropic.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [ ("providers", `Assoc [ ("mistral", `Assoc []) ]) ] );
                  ];
              at = "/spec/providers/mistral";
              reason = Not_allowed;
            };
          Patch_refused
            {
              why = "engines with none for the actors";
              schema = Inference;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/inference/anthropic.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc [ ("engines", `Assoc [ ("actors", `Null) ]) ] );
                  ];
              at = "/spec/engines/actors";
              reason = Missing_required;
            };
          Patch_refused
            {
              why = "a job's engine of a provider no engine can name";
              schema = Inference;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/inference/anthropic.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "engines",
                            `Assoc
                              [
                                ( "jobs",
                                  `Assoc
                                    [
                                      ( "yield",
                                        `Assoc
                                          [ ("provider", `String "mistral") ] );
                                    ] );
                              ] );
                        ] );
                  ];
              at = "/spec/engines/jobs/yield/provider";
              reason = Not_allowed;
            };
          Patch_refused
            {
              why = "a key written into the document instead of named";
              schema = Inference;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/inference/anthropic.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "providers",
                            `Assoc
                              [
                                ( "anthropic",
                                  `Assoc
                                    [
                                      ( "apiKey",
                                        `String "the-key-itself-pasted-in" );
                                    ] );
                              ] );
                        ] );
                  ];
              at = "/spec/providers/anthropic/apiKey";
              reason = Wrong_type;
            };
          Patch_refused
            {
              why = "a secret named by a variable name no shell has";
              schema = Inference;
              base =
                "cli/internal/launcher/testdata/kb/.xynolog/stack/inference/anthropic.yaml";
              patch =
                `Assoc
                  [
                    ( "spec",
                      `Assoc
                        [
                          ( "providers",
                            `Assoc
                              [
                                ( "anthropic",
                                  `Assoc
                                    [
                                      ( "apiKey",
                                        `Assoc [ ("fromEnv", `String "1KEY") ]
                                      );
                                    ] );
                              ] );
                        ] );
                  ];
              at = "/spec/providers/anthropic/apiKey/fromEnv";
              reason = Not_allowed;
            };
          Document_refused
            {
              why =
                "an unquoted no is the text no in YAML 1.2, so it is refused \
                 as a log level, not as a boolean";
              schema = Worker_pool;
              document =
                "apiVersion: xynolog.org/v1alpha1\n\
                 kind: WorkerPool\n\
                 metadata:\n\
                \  name: workers\n\
                 spec:\n\
                \  knowledgeBase: knowledge-base\n\
                \  logLevel: no\n\
                \  worker:\n\
                \    image: ghcr.io/xynolog/xynolog-worker:latest\n\
                \    resources: { limits: { memory: 2G } }\n";
              at = "/spec/logLevel";
              reason = Not_allowed;
            };
          Patch_accepted
            {
              why = "the fixture's project file, as it is";
              schema = Project_config;
              base = "cli/internal/launcher/testdata/kb/.xynolog/config.yaml";
              patch = `Assoc [];
            };
          Patch_accepted
            {
              why = "a project file with no version, which nothing changes";
              schema = Project_config;
              base = "cli/internal/launcher/testdata/kb/.xynolog/config.yaml";
              patch = `Assoc [ ("project", `Assoc [ ("version", `Null) ]) ];
            };
          Patch_refused
            {
              why = "a project file with a key nothing reads";
              schema = Project_config;
              base = "cli/internal/launcher/testdata/kb/.xynolog/config.yaml";
              patch =
                `Assoc
                  [
                    ( "site",
                      `Assoc [ ("adminEmail", `String "admin@example.com") ] );
                  ];
              at = "/site/adminEmail";
              reason = Unknown_field;
            };
          Patch_refused
            {
              why = "a project file with no identity";
              schema = Project_config;
              base = "cli/internal/launcher/testdata/kb/.xynolog/config.yaml";
              patch = `Assoc [ ("site", `Assoc [ ("domain", `Null) ]) ];
              at = "/site/domain";
              reason = Missing_required;
            };
          Document_refused
            {
              why = "a sync written as text";
              schema = Project_config;
              document =
                "project:\n\
                \  name: Test Knowledge Base\n\
                 git:\n\
                \  sync: \"yes\"\n\
                 site:\n\
                \  domain: example.github.io:test-kb\n\
                \  siteName: Test Knowledge Base\n";
              at = "/git/sync";
              reason = Wrong_type;
            };
          Document_accepted
            {
              why = "the Browser's document, as the launcher writes it";
              schema = Browser;
              document =
                "apiVersion: xynolog.org/v1alpha1\n\
                 kind: Browser\n\
                 metadata:\n\
                \  name: browser\n\
                 spec:\n\
                \  image: ghcr.io/xynolog/xynolog-browser:latest\n\
                \  resources:\n\
                \    limits:\n\
                \      memory: 1G\n\
                \  port: 3000\n";
            };
          Document_refused
            {
              why =
                "a Browser with no image: the document names the image it runs";
              schema = Browser;
              document =
                "apiVersion: xynolog.org/v1alpha1\n\
                 kind: Browser\n\
                 metadata:\n\
                \  name: browser\n\
                 spec:\n\
                \  resources:\n\
                \    limits:\n\
                \      memory: 1G\n\
                \  port: 3000\n";
              at = "/spec/image";
              reason = Missing_required;
            };
          Document_refused
            {
              why =
                "a Browser placed on an address: it is published on this \
                 machine's loopback alone";
              schema = Browser;
              document =
                "apiVersion: xynolog.org/v1alpha1\n\
                 kind: Browser\n\
                 metadata:\n\
                \  name: browser\n\
                 spec:\n\
                \  image: ghcr.io/xynolog/xynolog-browser:latest\n\
                \  resources:\n\
                \    limits:\n\
                \      memory: 1G\n\
                \  host: 0.0.0.0\n\
                \  port: 3000\n";
              at = "/spec/host";
              reason = Unknown_field;
            };
          Document_refused
            {
              why = "a Browser on a port no machine has";
              schema = Browser;
              document =
                "apiVersion: xynolog.org/v1alpha1\n\
                 kind: Browser\n\
                 metadata:\n\
                \  name: browser\n\
                 spec:\n\
                \  image: ghcr.io/xynolog/xynolog-browser:latest\n\
                \  resources:\n\
                \    limits:\n\
                \      memory: 1G\n\
                \  port: 70000\n";
              at = "/spec/port";
              reason = Not_allowed;
            };
          Document_accepted
            {
              why = "the workers' document, as the launcher writes it";
              schema = Worker_pool;
              document =
                "apiVersion: xynolog.org/v1alpha1\n\
                 kind: WorkerPool\n\
                 metadata:\n\
                \  name: workers\n\
                 spec:\n\
                \  logLevel: info\n\
                \  worker:\n\
                \    image: ghcr.io/xynolog/xynolog-worker:latest\n\
                \    resources:\n\
                \      limits:\n\
                \        memory: 2G\n";
            };
          Document_refused
            {
              why =
                "a document that names a knowledge base: the workers are the \
                 machine's, not one knowledge base's";
              schema = Worker_pool;
              document =
                "apiVersion: xynolog.org/v1alpha1\n\
                 kind: WorkerPool\n\
                 metadata:\n\
                \  name: workers\n\
                 spec:\n\
                \  knowledgeBase: knowledge-base\n\
                \  logLevel: info\n\
                \  worker:\n\
                \    image: ghcr.io/xynolog/xynolog-worker:latest\n\
                \    resources:\n\
                \      limits:\n\
                \        memory: 2G\n";
              at = "/spec/knowledgeBase";
              reason = Unknown_field;
            };
          Document_accepted
            {
              why = "workers this machine provides, each with models of its own";
              schema = Worker_pool;
              document =
                "apiVersion: xynolog.org/v1alpha1\n\
                 kind: WorkerPool\n\
                 metadata:\n\
                \  name: workers\n\
                 spec:\n\
                \  logLevel: info\n\
                \  worker:\n\
                \    image: ghcr.io/xynolog/xynolog-worker:latest\n\
                \    resources:\n\
                \      limits:\n\
                \        memory: 2G\n\
                \  workers:\n\
                \    - name: cloud\n\
                \      providers:\n\
                \        anthropic: { apiKey: { fromEnv: ANTHROPIC_API_KEY } }\n\
                \      jobs:\n\
                \        mark: { highlighting: { provider: anthropic, model: \
                 claude-sonnet-5-6 } }\n\
                \        yield: { provider: anthropic, model: \
                 claude-sonnet-5-6 }\n\
                \    - name: tags-only\n\
                \      providers:\n\
                \        ollama: {}\n\
                \      jobs:\n\
                \        mark: { tagging: { provider: ollama, model: \
                 \"gemma3:4b\" } }\n";
            };
          Document_refused
            {
              why = "a worker with no name";
              schema = Worker_pool;
              document =
                "apiVersion: xynolog.org/v1alpha1\n\
                 kind: WorkerPool\n\
                 metadata:\n\
                \  name: workers\n\
                 spec:\n\
                \  logLevel: info\n\
                \  worker:\n\
                \    image: ghcr.io/xynolog/xynolog-worker:latest\n\
                \    resources:\n\
                \      limits:\n\
                \        memory: 2G\n\
                \  workers:\n\
                \    - providers:\n\
                \        ollama: {}\n\
                \      jobs: {}\n";
              at = "/spec/workers/0/name";
              reason = Missing_required;
            };
          Document_refused
            {
              why =
                "local is each knowledge base's own worker, never one a \
                 machine provides";
              schema = Worker_pool;
              document =
                "apiVersion: xynolog.org/v1alpha1\n\
                 kind: WorkerPool\n\
                 metadata:\n\
                \  name: workers\n\
                 spec:\n\
                \  logLevel: info\n\
                \  worker:\n\
                \    image: ghcr.io/xynolog/xynolog-worker:latest\n\
                \    resources:\n\
                \      limits:\n\
                \        memory: 2G\n\
                \  workers:\n\
                \    - name: local\n\
                \      providers:\n\
                \        anthropic: { apiKey: { fromEnv: ANTHROPIC_API_KEY } }\n\
                \      jobs:\n\
                \        mark: { highlighting: { provider: anthropic, model: \
                 claude-sonnet-5-6 } }\n\
                \        yield: { provider: anthropic, model: \
                 claude-sonnet-5-6 }\n";
              at = "/spec/workers/0/name";
              reason = Not_allowed;
            };
          Document_refused
            {
              why = "a name no account could have";
              schema = Worker_pool;
              document =
                "apiVersion: xynolog.org/v1alpha1\n\
                 kind: WorkerPool\n\
                 metadata:\n\
                \  name: workers\n\
                 spec:\n\
                \  logLevel: info\n\
                \  worker:\n\
                \    image: ghcr.io/xynolog/xynolog-worker:latest\n\
                \    resources:\n\
                \      limits:\n\
                \        memory: 2G\n\
                \  workers:\n\
                \    - name: My Cloud\n\
                \      providers:\n\
                \        anthropic: { apiKey: { fromEnv: ANTHROPIC_API_KEY } }\n\
                \      jobs:\n\
                \        mark: { highlighting: { provider: anthropic, model: \
                 claude-sonnet-5-6 } }\n\
                \        yield: { provider: anthropic, model: \
                 claude-sonnet-5-6 }\n";
              at = "/spec/workers/0/name";
              reason = Not_allowed;
            };
          Document_refused
            {
              why =
                "a worker asks no model for the Librarian: it does jobs alone";
              schema = Worker_pool;
              document =
                "apiVersion: xynolog.org/v1alpha1\n\
                 kind: WorkerPool\n\
                 metadata:\n\
                \  name: workers\n\
                 spec:\n\
                \  logLevel: info\n\
                \  worker:\n\
                \    image: ghcr.io/xynolog/xynolog-worker:latest\n\
                \    resources:\n\
                \      limits:\n\
                \        memory: 2G\n\
                \  workers:\n\
                \    - name: cloud\n\
                \      providers:\n\
                \        anthropic: { apiKey: { fromEnv: ANTHROPIC_API_KEY } }\n\
                \      jobs:\n\
                \        mark: { highlighting: { provider: anthropic, model: \
                 claude-sonnet-5-6 } }\n\
                \        yield: { provider: anthropic, model: \
                 claude-sonnet-5-6 }\n\
                \      actors: {}\n";
              at = "/spec/workers/0/actors";
              reason = Unknown_field;
            };
          Document_refused
            {
              why =
                "a worker does not name its image: every worker of the machine \
                 runs one";
              schema = Worker_pool;
              document =
                "apiVersion: xynolog.org/v1alpha1\n\
                 kind: WorkerPool\n\
                 metadata:\n\
                \  name: workers\n\
                 spec:\n\
                \  logLevel: info\n\
                \  worker:\n\
                \    image: ghcr.io/xynolog/xynolog-worker:latest\n\
                \    resources:\n\
                \      limits:\n\
                \        memory: 2G\n\
                \  workers:\n\
                \    - name: cloud\n\
                \      providers:\n\
                \        anthropic: { apiKey: { fromEnv: ANTHROPIC_API_KEY } }\n\
                \      jobs:\n\
                \        mark: { highlighting: { provider: anthropic, model: \
                 claude-sonnet-5-6 } }\n\
                \        yield: { provider: anthropic, model: \
                 claude-sonnet-5-6 }\n\
                \      image: ghcr.io/xynolog/xynolog-worker:latest\n";
              at = "/spec/workers/0/image";
              reason = Unknown_field;
            };
        ];
    }
