open Xynolog_protocol_schema

let v =
  Author.component "KnowledgeGraph"
    (Author.schema
       ~description:
         "Knowledge graph gathered for an LLM context — a shared backbone in \
          which resources AND annotations are typed nodes, connected by typed \
          (optionally bidirectional) edges. Flattened views the \
          matcher/generation read (connections, citedBy, siblings) are derived \
          from these nodes/edges."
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
               () );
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
               () );
           ( "truncated",
             Author.schema
               ~description:
                 "Whether the graph stopped taking resources at its ceiling of \
                  200 resource nodes, so that a resource within the depth \
                  asked for is not in it. Present, and true, only then"
               ~type_:[ Boolean ] () );
         ]
       ~required:[ "nodes"; "edges" ] ())
