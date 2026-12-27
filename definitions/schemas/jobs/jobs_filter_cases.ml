open Xynolog_protocol_schema

let v =
  Author.table_schema "jobs" "filter-cases"
    (Author.schema
       ~description:
         "definitions/tables/jobs/filter_cases.ml: whether a job matches a \
          filter."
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
                        ( "filter",
                          Author.schema ~ref_:(Author.ref Job_filter.v) () );
                        ( "job",
                          Author.schema
                            ~description:
                              "The job description as `job:queued` carries it \
                               or as the queue holds it. It may be partial, as \
                               a description a filter is compared with can be, \
                               so it requires nothing of its parameters."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "jobType",
                                  Author.schema ~ref_:(Author.ref Job_type.v) ()
                                );
                                ( "params",
                                  Author.schema ~type_:[ Object ]
                                    ~properties:
                                      [
                                        ( "motivation",
                                          Author.schema
                                            ~ref_:(Author.ref Motivation.v) ()
                                        );
                                        ( "yields",
                                          Author.schema
                                            ~ref_:(Author.ref Job_yield.v) () );
                                        ( "mediaType",
                                          Author.schema
                                            ~ref_:
                                              (Author.ref
                                                 Derived_text_media_type.v)
                                            () );
                                        ( "schemaId",
                                          Author.schema ~type_:[ String ] () );
                                        ( "categories",
                                          Author.schema ~type_:[ Array ]
                                            ~items:
                                              (Author.schema ~type_:[ String ]
                                                 ())
                                            () );
                                        ( "title",
                                          Author.schema ~type_:[ String ] () );
                                        ( "storageUri",
                                          Author.schema ~type_:[ String ] () );
                                        ( "outputMediaType",
                                          Author.schema
                                            ~ref_:
                                              (Author.ref Supported_media_type.v)
                                            () );
                                        ( "tone",
                                          Author.schema ~type_:[ String ] () );
                                        ( "language",
                                          Author.schema ~type_:[ String ] () );
                                        ( "entityTypes",
                                          Author.schema ~type_:[ Array ]
                                            ~items:
                                              (Author.schema ~type_:[ String ]
                                                 ())
                                            () );
                                        ( "resourceId",
                                          Author.schema
                                            ~ref_:(Author.ref Resource_id.v) ()
                                        );
                                      ]
                                    ~additional_properties:
                                      (Boolean_schema false) () );
                              ]
                            ~required:[ "jobType"; "params" ]
                            ~additional_properties:(Boolean_schema false) () );
                        ("matches", Author.schema ~type_:[ Boolean ] ());
                      ]
                    ~required:[ "why"; "filter"; "job"; "matches" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
