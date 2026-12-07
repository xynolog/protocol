open Xynolog_protocol_schema

let v =
  Author.table_schema "annotations" "reader-cases"
    (Author.schema
       ~description:
         "definitions/tables/annotations/reader_cases.ml: what each annotation \
          reader answers of an annotation."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "readers",
             Author.schema
               ~description:
                 "Each reader, by the name every SDK spells in its own \
                  convention."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ String ] ~pattern:"^[a-z][A-Za-z]*$" ())
               ~min_items:1 ~unique_items:true () );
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
                        ( "annotation",
                          Author.schema ~ref_:(Author.ref Annotation.v) () );
                        ( "reads",
                          Author.schema
                            ~description:
                              "What each reader answers, null for nothing; \
                               textQuoteSelector is null where the target has \
                               no selector to give it."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "bodySource",
                                  Author.schema
                                    ~any_of:
                                      [
                                        Author.schema
                                          ~ref_:(Author.ref Resource_id.v) ();
                                        Author.schema ~type_:[ Null ] ();
                                      ]
                                    () );
                                ( "isBodyResolved",
                                  Author.schema ~type_:[ Boolean ] () );
                                ( "targetSource",
                                  Author.schema ~ref_:(Author.ref Resource_id.v)
                                    () );
                                ( "targetSelector",
                                  Author.schema
                                    ~any_of:
                                      [
                                        Author.schema
                                          ~ref_:
                                            (Author.ref Annotation_selector.v)
                                          ();
                                        Author.schema ~type_:[ Null ] ();
                                      ]
                                    () );
                                ( "isHighlight",
                                  Author.schema ~type_:[ Boolean ] () );
                                ( "isReference",
                                  Author.schema ~type_:[ Boolean ] () );
                                ( "isAssessment",
                                  Author.schema ~type_:[ Boolean ] () );
                                ( "isComment",
                                  Author.schema ~type_:[ Boolean ] () );
                                ("isTag", Author.schema ~type_:[ Boolean ] ());
                                ( "commentText",
                                  Author.schema ~type_:[ String; Null ] () );
                                ( "isStubReference",
                                  Author.schema ~type_:[ Boolean ] () );
                                ( "isResolvedReference",
                                  Author.schema ~type_:[ Boolean ] () );
                                ("exactText", Author.schema ~type_:[ String ] ());
                                ( "annotationExactText",
                                  Author.schema ~type_:[ String ] () );
                                ( "textQuoteSelector",
                                  Author.schema
                                    ~any_of:
                                      [
                                        Author.schema
                                          ~ref_:
                                            (Author.ref Text_quote_selector.v)
                                          ();
                                        Author.schema ~type_:[ Null ] ();
                                      ]
                                    () );
                                ( "entityTypes",
                                  Author.schema ~type_:[ Array ]
                                    ~items:(Author.schema ~type_:[ String ] ())
                                    () );
                                ( "tagCategory",
                                  Author.schema ~type_:[ String; Null ] () );
                                ( "tagSchemaId",
                                  Author.schema
                                    ~any_of:
                                      [
                                        Author.schema
                                          ~ref_:
                                            (Author.ref_at Tagging_job_params.v
                                               "/properties/schemaId")
                                          ();
                                        Author.schema ~type_:[ Null ] ();
                                      ]
                                    () );
                              ]
                            ~required:
                              [
                                "bodySource";
                                "isBodyResolved";
                                "targetSource";
                                "targetSelector";
                                "isHighlight";
                                "isReference";
                                "isAssessment";
                                "isComment";
                                "isTag";
                                "commentText";
                                "isStubReference";
                                "isResolvedReference";
                                "exactText";
                                "annotationExactText";
                                "textQuoteSelector";
                                "entityTypes";
                                "tagCategory";
                                "tagSchemaId";
                              ]
                            ~additional_properties:(Boolean_schema false) () );
                      ]
                    ~required:[ "why"; "annotation"; "reads" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "readers"; "cases" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
