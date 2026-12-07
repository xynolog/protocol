open Xynolog_protocol_schema

let v =
  Author.table_schema "text" "chunk-cases"
    (Author.schema
       ~description:
         "definitions/tables/text/chunk_cases.ml: how the worker cuts a text \
          into chunks under a chunking, and the chunkings it refuses."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ("defaults", Author.schema ~ref_:(Author.ref Smelter_chunking.v) ());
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
                          Author.schema ~description:"The text."
                            ~type_:[ String ] () );
                        ( "estimatedTokens",
                          Author.schema
                            ~description:
                              "Its length in code points divided by four, \
                               rounded up."
                            ~type_:[ Integer ] ~minimum:0.
                            ~maximum:9007199254740991. () );
                        ( "chunking",
                          Author.schema ~ref_:(Author.ref Smelter_chunking.v) ()
                        );
                        ( "chunks",
                          Author.schema
                            ~description:"The text's chunks under the chunking."
                            ~type_:[ Array ]
                            ~items:(Author.schema ~type_:[ String ] ())
                            () );
                        ( "cuts",
                          Author.schema ~description:"The walk of cuts from 0."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ Object ]
                                 ~properties:
                                   [
                                     ( "at",
                                       Author.schema
                                         ~description:
                                           "The offset the cut is made at, in \
                                            code points."
                                         ~type_:[ Integer ] ~minimum:0.
                                         ~maximum:9007199254740991. () );
                                     ( "piece",
                                       Author.schema
                                         ~description:
                                           "The text from `at` to the cut, \
                                            trimmed."
                                         ~type_:[ String ] () );
                                     ( "next",
                                       Author.schema
                                         ~description:
                                           "Where the next cut starts, in code \
                                            points."
                                         ~type_:[ Integer ] ~minimum:0.
                                         ~maximum:9007199254740991. () );
                                   ]
                                 ~required:[ "at"; "piece"; "next" ]
                                 ~additional_properties:(Boolean_schema false)
                                 ())
                            () );
                      ]
                    ~required:
                      [
                        "why";
                        "text";
                        "estimatedTokens";
                        "chunking";
                        "chunks";
                        "cuts";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
           ( "refused",
             Author.schema ~description:"Chunkings refused when they are made."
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
                        ( "chunking",
                          Author.schema
                            ~description:
                              "A chunking outside SmelterConfig's bounds, \
                               which is why it is refused: two numbers of \
                               tokens."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "chunkSize",
                                  Author.schema ~type_:[ Integer ]
                                    ~minimum:(-9007199254740991.)
                                    ~maximum:9007199254740991. () );
                                ( "overlap",
                                  Author.schema ~type_:[ Integer ]
                                    ~minimum:(-9007199254740991.)
                                    ~maximum:9007199254740991. () );
                              ]
                            ~required:[ "chunkSize"; "overlap" ]
                            ~additional_properties:(Boolean_schema false) () );
                      ]
                    ~required:[ "why"; "chunking" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "defaults"; "cases"; "refused" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
