open Xynolog_protocol_schema

let v =
  Author.table_schema "librarian" "derive-views-cases"
    (Author.schema
       ~description:
         "definitions/tables/librarian/derive_views_cases.ml: a knowledge \
          graph, its main resource, and the flat views read off it."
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
                            ~ref_:(Author.ref Knowledge_graph_views.v)
                            () );
                      ]
                    ~required:[ "why"; "graph"; "resource"; "views" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
