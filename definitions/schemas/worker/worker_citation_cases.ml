open Xynolog_protocol_schema

let v =
  Author.table_schema "worker" "citation-cases"
    (Author.schema
       ~description:
         "definitions/tables/worker/citation_cases.ml: how a worker resolves \
          the citation tokens of a text it generated, and which ids a gathered \
          context makes citable."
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
                        ( "text",
                          Author.schema
                            ~description:
                              "The text the model wrote, with its tokens."
                            ~type_:[ String ] () );
                        ( "format",
                          Author.schema
                            ~description:
                              "The media type the text is written in."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "text/plain";
                                String_literal "text/markdown";
                                String_literal "application/pdf";
                              ]
                            () );
                        ( "contextResourceIds",
                          Author.schema
                            ~description:
                              "What the context makes citable as a resource: \
                               the ids it holds, as it holds them, some of \
                               which may be no ResourceId."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ String ] ~min_length:1 ())
                            ~unique_items:true () );
                        ( "contextAnnotationIds",
                          Author.schema
                            ~description:
                              "What the context makes citable as an \
                               annotation: the ids it holds, as it holds them, \
                               some of which may be no AnnotationId."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ String ] ~min_length:1 ())
                            ~unique_items:true () );
                        ( "contextNames",
                          Author.schema
                            ~description:
                              "The name the context gives each resource, by \
                               its id."
                            ~type_:[ Object ]
                            ~additional_properties:
                              (Author.schema ~description:"A resource's name."
                                 ~type_:[ String ] ~min_length:1 ())
                            () );
                        ( "resolved",
                          Author.schema
                            ~description:"What the text resolves to."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "text",
                                  Author.schema
                                    ~description:
                                      "The text with its tokens taken out."
                                    ~type_:[ String ] () );
                                ( "citations",
                                  Author.schema
                                    ~description:"Each citation, in order."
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
                                             ( "annotationId",
                                               Author.schema
                                                 ~ref_:
                                                   (Author.ref Annotation_id.v)
                                                 () );
                                             ( "start",
                                               Author.schema
                                                 ~description:
                                                   "Its start in the resolved \
                                                    text, in code points."
                                                 ~type_:[ Integer ] ~minimum:0.
                                                 ~maximum:9007199254740991. ()
                                             );
                                             ( "end",
                                               Author.schema
                                                 ~description:
                                                   "Its end in the resolved \
                                                    text, in code points."
                                                 ~type_:[ Integer ] ~minimum:0.
                                                 ~maximum:9007199254740991. ()
                                             );
                                             ( "exact",
                                               Author.schema
                                                 ~description:
                                                   "The text between them."
                                                 ~type_:[ String ] ~min_length:1
                                                 () );
                                           ]
                                         ~required:
                                           [
                                             "resourceId";
                                             "start";
                                             "end";
                                             "exact";
                                           ]
                                         ~additional_properties:
                                           (Boolean_schema false) ())
                                    () );
                              ]
                            ~required:[ "text"; "citations" ]
                            ~additional_properties:(Boolean_schema false) () );
                        ( "dropped",
                          Author.schema
                            ~description:
                              "The first id of each dropped citation, in order."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ String ] ~min_length:1 ())
                            () );
                      ]
                    ~required:
                      [
                        "why";
                        "text";
                        "format";
                        "contextResourceIds";
                        "contextAnnotationIds";
                        "contextNames";
                        "resolved";
                        "dropped";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
           ( "contexts",
             Author.schema
               ~description:
                 "Which ids a gathered context makes citable, and the names it \
                  gives them."
               ~type_:[ Array ]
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
                        ( "context",
                          Author.schema
                            ~any_of:
                              [
                                Author.schema
                                  ~ref_:(Author.ref Gathered_context.v)
                                  ();
                                Author.schema ~type_:[ Null ] ();
                              ]
                            () );
                        ( "resourceIds",
                          Author.schema
                            ~description:
                              "The resources the context makes citable."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~ref_:(Author.ref Resource_id.v) ())
                            ~unique_items:true () );
                        ( "annotationIds",
                          Author.schema
                            ~description:
                              "The annotations the context makes citable."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~ref_:(Author.ref Annotation_id.v)
                                 ())
                            ~unique_items:true () );
                        ( "names",
                          Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/cases/items/properties/contextNames")
                            () );
                      ]
                    ~required:
                      [
                        "why";
                        "context";
                        "resourceIds";
                        "annotationIds";
                        "names";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "cases"; "contexts" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
