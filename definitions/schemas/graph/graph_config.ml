open Xynolog_protocol_schema

let v =
  Author.schema_file "graph" "GraphConfig"
    (Author.schema
       ~description:
         "The graph database a service writes or reads, and what that kind of \
          database needs to be reached: one of the kinds `xynolog-graph` has a \
          store for, told apart by `type`. A secret is never a value here: a \
          database's password is named by the environment variable that holds \
          it."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Neo4j_graph_config.v) ();
           Author.schema ~ref_:(Author.ref Janus_graph_config.v) ();
           Author.schema ~ref_:(Author.ref Neptune_graph_config.v) ();
           Author.schema ~ref_:(Author.ref Memory_graph_config.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                ("neo4j", Neo4j_graph_config.v);
                ("janusgraph", Janus_graph_config.v);
                ("neptune", Neptune_graph_config.v);
                ("memory", Memory_graph_config.v);
              ]
            "type")
       ())
