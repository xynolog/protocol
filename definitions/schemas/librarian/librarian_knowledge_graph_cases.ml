open Xynolog_protocol_schema

let v =
  Author.table_schema "librarian" "knowledge-graph-cases"
    (Author.schema
       ~description:
         "definitions/tables/librarian/knowledge_graph_cases.ml: what the \
          graph store and the views answer, and the knowledge graph a \
          Librarian builds for one resource, or the failure."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~one_of:
                      [
                        Author.schema ~title:"Answers"
                          ~description:"A build that answers a graph."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "resource",
                                Author.schema ~ref_:(Author.ref Resource_id.v)
                                  () );
                              ( "depth",
                                Author.schema
                                  ~description:
                                    "How many links out from the resource the \
                                     graph is built; 1 where a case states \
                                     none."
                                  ~type_:[ Integer ] ~minimum:1. ~maximum:3. ()
                              );
                              ( "graph",
                                Author.schema
                                  ~description:"What the graph store answers."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "resource",
                                        Author.schema
                                          ~description:
                                            "What the store answers each time \
                                             it is asked for the resource, in \
                                             order: its description, or null \
                                             where it does not hold it yet."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema
                                               ~any_of:
                                                 [
                                                   Author.schema
                                                     ~ref_:
                                                       (Author.ref
                                                          Resource_descriptor.v)
                                                     ();
                                                   Author.schema ~type_:[ Null ]
                                                     ();
                                                 ]
                                               ())
                                          ~min_items:1 () );
                                      ( "connections",
                                        Author.schema
                                          ~description:
                                            "The resource's connections, in \
                                             the order the store gives them."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "resource",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.ref
                                                            Resource_descriptor
                                                            .v)
                                                       () );
                                                   ( "bidirectional",
                                                     Author.schema
                                                       ~description:
                                                         "Whether the \
                                                          connection goes both \
                                                          ways."
                                                       ~type_:[ Boolean ] () );
                                                 ]
                                               ~required:
                                                 [ "resource"; "bidirectional" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ())
                                          () );
                                      ( "referencedBy",
                                        Author.schema
                                          ~description:
                                            "The annotations that refer to the \
                                             resource, in the order the store \
                                             gives them."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema
                                               ~ref_:(Author.ref Annotation.v)
                                               ())
                                          () );
                                      ( "annotations",
                                        Author.schema
                                          ~description:
                                            "The annotations on the resource, \
                                             in the order the store gives \
                                             them."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema
                                               ~ref_:(Author.ref Annotation.v)
                                               ())
                                          () );
                                      ( "further",
                                        Author.schema
                                          ~description:
                                            "What the store answers of each \
                                             resource beyond the one asked \
                                             for, by that resource's id."
                                          ~type_:[ Object ]
                                          ~additional_properties:
                                            (Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ( "connections",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.local
                                                            "/properties/cases/items/oneOf/0/properties/graph/properties/connections")
                                                       () );
                                                   ( "referencedBy",
                                                     Author.schema
                                                       ~ref_:
                                                         (Author.local
                                                            "/properties/cases/items/oneOf/0/properties/graph/properties/referencedBy")
                                                       () );
                                                 ]
                                               ~required:
                                                 [
                                                   "connections"; "referencedBy";
                                                 ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ())
                                          () );
                                    ]
                                  ~required:
                                    [
                                      "resource";
                                      "connections";
                                      "referencedBy";
                                      "annotations";
                                    ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                              ( "views",
                                Author.schema
                                  ~description:
                                    "The resource views that exist, by \
                                     resource id."
                                  ~type_:[ Object ]
                                  ~additional_properties:
                                    (Author.schema
                                       ~ref_:(Author.ref Resource_view.v)
                                       ())
                                  () );
                              ( "applied",
                                Author.schema
                                  ~description:
                                    "Whether the Weaver's applied signal for \
                                     the resource, at the sequence its view \
                                     states, has arrived."
                                  ~type_:[ Boolean ] () );
                              ( "waited",
                                Author.schema
                                  ~description:
                                    "How many milliseconds passed in waiting \
                                     before the answer."
                                  ~type_:[ Integer ] ~minimum:0.
                                  ~maximum:9007199254740991. () );
                              ( "knowledgeGraph",
                                Author.schema
                                  ~ref_:(Author.ref Knowledge_graph.v)
                                  () );
                            ]
                          ~required:
                            [
                              "why";
                              "resource";
                              "graph";
                              "views";
                              "applied";
                              "waited";
                              "knowledgeGraph";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"Fails"
                          ~description:"A build that fails." ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "resource",
                                Author.schema ~ref_:(Author.ref Resource_id.v)
                                  () );
                              ( "depth",
                                Author.schema
                                  ~description:
                                    "How many links out from the resource the \
                                     graph is built; 1 where a case states \
                                     none."
                                  ~type_:[ Integer ] ~minimum:1. ~maximum:3. ()
                              );
                              ( "graph",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/graph")
                                  () );
                              ( "views",
                                Author.schema
                                  ~description:
                                    "The resource views that exist, by \
                                     resource id."
                                  ~type_:[ Object ]
                                  ~additional_properties:
                                    (Author.schema
                                       ~ref_:(Author.ref Resource_view.v)
                                       ())
                                  () );
                              ( "applied",
                                Author.schema
                                  ~description:
                                    "Whether the Weaver's applied signal for \
                                     the resource, at the sequence its view \
                                     states, has arrived."
                                  ~type_:[ Boolean ] () );
                              ( "waited",
                                Author.schema
                                  ~description:
                                    "How many milliseconds passed in waiting \
                                     before the answer."
                                  ~type_:[ Integer ] ~minimum:0.
                                  ~maximum:9007199254740991. () );
                              ( "fails",
                                Author.schema
                                  ~description:
                                    "Why nothing is built: `unknown` where \
                                     neither the store nor the views hold the \
                                     resource, `behind` where the views hold \
                                     it and the store never comes to."
                                  ~type_:[ String ]
                                  ~enum:
                                    [
                                      String_literal "unknown";
                                      String_literal "behind";
                                    ]
                                  () );
                            ]
                          ~required:
                            [
                              "why";
                              "resource";
                              "graph";
                              "views";
                              "applied";
                              "waited";
                              "fails";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
