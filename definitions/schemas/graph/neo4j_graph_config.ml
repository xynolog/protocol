open Xynolog_protocol_schema

let v =
  Author.schema_file "graph" "Neo4jGraphConfig"
    (Author.schema ~description:"A graph kept in a Neo4j database."
       ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "neo4j" ] ()
           );
           ( "uri",
             Author.schema
               ~description:
                 "Where the database is reached (`bolt://host:7687`)."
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
       ~required:[ "type"; "uri"; "username"; "passwordEnv"; "database" ]
       ~additional_properties:(Boolean_schema false) ())
