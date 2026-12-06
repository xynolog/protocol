open Xynolog_protocol_schema

let v =
  Author.table_schema "librarian" "derive-views-cases"
    (Author.schema
       ~description:
         "librarian/derive-views-cases.json: a knowledge graph, its main \
          resource, and the flat views read off it."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "why",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Case_table.v
                                 "/properties/cases/items/properties/why")
                            () );
                        ( "graph",
                          Author.schema ~ref_:(Author.ref Knowledge_graph.v) ()
                        );
                        ( "resource",
                          Author.schema ~ref_:(Author.ref Resource_id.v) () );
                        ( "annotation",
                          Author.schema ~ref_:(Author.ref Annotation_id.v) () );
                        ( "views",
                          Author.schema
                            ~description:"The views read off the graph."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "connections",
                                  Author.schema
                                    ~description:
                                      "One for each edge from the main \
                                       resource that is no citation, in the \
                                       order of the edges."
                                    ~type_:[ Array ]
                                    ~items:
                                      (Author.schema ~type_:[ Object ]
                                         ~properties:
                                           [
                                             ( "resourceId",
                                               Author.schema
                                                 ~ref_:
                                                   (Author.ref Resource_id.v) ()
                                             );
                                             ( "resourceName",
                                               Author.schema
                                                 ~description:
                                                   "The name of the edge's \
                                                    target: its node's label, \
                                                    or its id where the graph \
                                                    has no node for it."
                                                 ~type_:[ String ] () );
                                             ( "entityTypes",
                                               Author.schema
                                                 ~description:
                                                   "The entity types of the \
                                                    target's node, none where \
                                                    it has no node or its node \
                                                    states none."
                                                 ~type_:[ Array ]
                                                 ~items:
                                                   (Author.schema
                                                      ~type_:[ String ] ())
                                                 () );
                                             ( "bidirectional",
                                               Author.schema
                                                 ~description:
                                                   "The edge's flag, false \
                                                    where it states none."
                                                 ~type_:[ Boolean ] () );
                                           ]
                                         ~required:
                                           [
                                             "resourceId";
                                             "resourceName";
                                             "entityTypes";
                                             "bidirectional";
                                           ]
                                         ~additional_properties:
                                           (Boolean_schema false) ())
                                    () );
                                ( "citedBy",
                                  Author.schema
                                    ~description:
                                      "One for each resource that cites the \
                                       main resource, in the order of its \
                                       first citation."
                                    ~type_:[ Array ]
                                    ~items:
                                      (Author.schema ~type_:[ Object ]
                                         ~properties:
                                           [
                                             ( "resourceId",
                                               Author.schema
                                                 ~ref_:
                                                   (Author.ref Resource_id.v) ()
                                             );
                                             ( "resourceName",
                                               Author.schema
                                                 ~description:
                                                   "Its node's label, or its \
                                                    id where the graph has no \
                                                    node for it."
                                                 ~type_:[ String ] () );
                                           ]
                                         ~required:
                                           [ "resourceId"; "resourceName" ]
                                         ~additional_properties:
                                           (Boolean_schema false) ())
                                    () );
                                ( "citedByCount",
                                  Author.schema
                                    ~description:
                                      "How many resources cite the main \
                                       resource."
                                    ~type_:[ Integer ] ~minimum:0.
                                    ~maximum:9007199254740991. () );
                                ( "siblingEntityTypes",
                                  Author.schema
                                    ~description:
                                      "The entity types of the annotations on \
                                       the main resource but the focal one, \
                                       each once, in the order they are first \
                                       stated."
                                    ~type_:[ Array ]
                                    ~items:(Author.schema ~type_:[ String ] ())
                                    () );
                              ]
                            ~required:
                              [
                                "connections";
                                "citedBy";
                                "citedByCount";
                                "siblingEntityTypes";
                              ]
                            ~additional_properties:(Boolean_schema false) () );
                      ]
                    ~required:[ "why"; "graph"; "resource"; "views" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
