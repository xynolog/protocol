open Xynolog_protocol_schema

let most_nodes = 500
let most_edges = 1000

(* The most resource nodes a graph holds once it reaches past its first link
   out. *)
let most_resources_further_out = 200

let v =
  Author.component "KnowledgeGraph"
    (Author.schema
       ~description:
         "Knowledge graph gathered for an LLM context — a shared backbone in \
          which resources AND annotations are typed nodes, connected by typed \
          (optionally bidirectional) edges. The flat views the matcher and \
          generation read, KnowledgeGraphViews, are derived from these nodes \
          and edges."
       ~type_:[ Object ]
       ~properties:
         [
           ( "nodes",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~one_of:
                      [
                        Author.schema
                          ~ref_:(Author.ref Graph_resource_node.v)
                          ();
                        Author.schema
                          ~ref_:(Author.ref Graph_annotation_node.v)
                          ();
                      ]
                    ~discriminator:
                      (Author.discriminator
                         ~mapping:
                           [
                             ("resource", Graph_resource_node.v);
                             ("annotation", Graph_annotation_node.v);
                           ]
                         "type")
                    ())
               ~max_items:most_nodes () );
           ( "edges",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ("source", Author.schema ~type_:[ String ] ());
                        ("target", Author.schema ~type_:[ String ] ());
                        ( "type",
                          Author.schema
                            ~description:
                              "Edge kind: `annotation-of` (an annotation → the \
                               resource it lives on), `cites` (a citing \
                               linking annotation → the focal resource), or \
                               `link` (a resource → a resource it links to)"
                            ~type_:[ String ] () );
                        ( "bidirectional",
                          Author.schema
                            ~description:
                              "Whether the connection goes both ways. Absent \
                               on a `link` edge found through what cites a \
                               resource, which says nothing of the way back"
                            ~type_:[ Boolean ] () );
                        ( "metadata",
                          Author.schema ~type_:[ Object ]
                            ~additional_properties:(Author.schema ()) () );
                      ]
                    ~required:[ "source"; "target"; "type" ]
                    ())
               ~max_items:most_edges () );
           ( "truncated",
             Author.schema
               ~description:
                 (Printf.sprintf
                    "Whether one of the graph's bounds kept something within \
                     the depth asked for out of it: the most nodes it holds, \
                     %d; the most edges, %d; or, beyond the first link out, \
                     the most resource nodes, %d. Present, and true, only then"
                    most_nodes most_edges most_resources_further_out)
               ~type_:[ Boolean ] () );
         ]
       ~required:[ "nodes"; "edges" ] ())
