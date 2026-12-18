open Xynolog_protocol_schema

let v =
  Author.schema_file "graph" "Neo4jGraphConfig"
    (Author.schema
       ~description:
         "A graph kept in a Neo4j database, reached at two addresses of the \
          one server: its Bolt `uri`, which the services that speak Bolt read, \
          and its `queryApiUrl`, which the services that speak HTTP read."
       ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "neo4j" ] ()
           );
           ( "uri",
             Author.schema
               ~description:
                 "Where the database is reached over Bolt \
                  (`bolt://host:7687`). The services that speak Bolt read it: \
                  the Python Weaver and the Python Librarian."
               ~type_:[ String ] ~min_length:1 () );
           ( "queryApiUrl",
             Author.schema
               ~description:
                 "The address the server's Query API is reached at, over HTTP \
                  (`http://host:7474`): the same server as `uri`. The services \
                  that speak HTTP read it, as the Rust graph drivers do, and \
                  name the database in each request's path \
                  (`/db/<database>/query/v2`)."
               ~type_:[ String ] ~min_length:1 () );
           ( "username",
             Author.schema ~description:"The user the service connects as."
               ~type_:[ String ] ~min_length:1 () );
           ( "passwordEnv",
             Author.schema
               ~description:
                 "The environment variable holding that user's password. The \
                  password is never a value here."
               ~type_:[ String ] ~min_length:1 () );
           ( "database",
             Author.schema
               ~description:"Which of the server's databases holds the graph."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:
         [ "type"; "uri"; "queryApiUrl"; "username"; "passwordEnv"; "database" ]
       ~additional_properties:(Boolean_schema false) ())
