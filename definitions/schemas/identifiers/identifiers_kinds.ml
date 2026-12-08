open Xynolog_protocol_schema

let v =
  Author.table_schema "identifiers" "kinds"
    (Author.schema
       ~description:
         "definitions/tables/identifiers/kinds.ml: the kinds of id the \
          protocol names, the properties that carry each, and the properties \
          named like an id that carry something else."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "kinds",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "schema",
                          Author.schema
                            ~description:
                              "The component under components/schemas that \
                               states the kind, by name."
                            ~type_:[ String ] ~pattern:"^[A-Z][A-Za-z0-9]*$" ()
                        );
                        ( "properties",
                          Author.schema
                            ~description:
                              "The property names that always carry the kind: \
                               none when every name that carries it also \
                               carries something else."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ String ]
                                 ~pattern:"^_?[a-z][A-Za-z0-9]*$" ())
                            ~unique_items:true () );
                        ( "accepts",
                          Author.schema
                            ~description:"Strings the kind's rule takes."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ Object ]
                                 ~properties:
                                   [
                                     ( "id",
                                       Author.schema
                                         ~description:
                                           "A string the kind's rule is asked \
                                            about."
                                         ~type_:[ String ] () );
                                     ( "why",
                                       Author.schema
                                         ~ref_:
                                           (Author.ref_at Case_table.v
                                              "/properties/cases/items/properties/why")
                                         () );
                                   ]
                                 ~required:[ "id"; "why" ]
                                 ~additional_properties:(Boolean_schema false)
                                 ())
                            ~min_items:1 () );
                        ( "refuses",
                          Author.schema
                            ~description:
                              "Strings the kind's rule does not take."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~ref_:
                                   (Author.local
                                      "/properties/kinds/items/properties/accepts/items")
                                 ())
                            ~min_items:1 () );
                      ]
                    ~required:[ "schema"; "properties"; "accepts"; "refuses" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "others",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "property",
                          Author.schema
                            ~description:"A property named like an id."
                            ~type_:[ String ] ~pattern:"^[a-z][A-Za-z0-9]*$" ()
                        );
                        ( "docs",
                          Author.schema ~description:"What it carries instead."
                            ~type_:[ String ] ~pattern:"\\S" () );
                      ]
                    ~required:[ "property"; "docs" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "kinds"; "others" ]
       ~additional_properties:(Boolean_schema false) ())
