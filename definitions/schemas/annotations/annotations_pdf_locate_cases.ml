open Xynolog_protocol_schema

let v =
  Author.table_schema "annotations" "pdf-locate-cases"
    (Author.schema
       ~description:
         "definitions/tables/annotations/pdf_locate_cases.ml: where a span of \
          a PDF's anchored text is on its pages, where a claim is in a text, \
          and which place a citation lands on."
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
                        ( "anchored",
                          Author.schema ~ref_:(Author.ref Anchored_text.v) () );
                        ( "span",
                          Author.schema
                            ~description:"A span, by its offsets alone."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "start",
                                  Author.schema
                                    ~description:
                                      "The offset the span starts at, in code \
                                       points."
                                    ~type_:[ Integer ] ~minimum:0.
                                    ~maximum:9007199254740991. () );
                                ( "end",
                                  Author.schema
                                    ~description:
                                      "The offset just past it, in code points."
                                    ~type_:[ Integer ] ~minimum:0.
                                    ~maximum:9007199254740991. () );
                              ]
                            ~required:[ "start"; "end" ]
                            ~additional_properties:(Boolean_schema false) () );
                        ( "overlapping",
                          Author.schema
                            ~description:
                              "The items the span overlaps, in the order the \
                               anchored text has them."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~ref_:(Author.ref Pdf_text_item.v)
                                 ())
                            () );
                        ( "rects",
                          Author.schema
                            ~description:
                              "One rectangle for each line of each page the \
                               span touches."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~ref_:(Author.ref Pdf_coordinate.v)
                                 ())
                            () );
                        ( "fragments",
                          Author.schema
                            ~description:
                              "The fragment of each rectangle, in the same \
                               order."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~ref_:
                                   (Author.ref_at Fragment_selector.v
                                      "/properties/value")
                                 ())
                            () );
                      ]
                    ~required:
                      [
                        "why";
                        "anchored";
                        "span";
                        "overlapping";
                        "rects";
                        "fragments";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "claims",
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
                        ( "claim",
                          Author.schema ~description:"The claim looked for."
                            ~type_:[ String ] () );
                        ( "spans",
                          Author.schema
                            ~description:
                              "Every place the text has the claim, in the \
                               text's order."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~ref_:
                                   (Author.local
                                      "/properties/cases/items/properties/span")
                                 ())
                            () );
                      ]
                    ~required:[ "why"; "text"; "claim"; "spans" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "landing",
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
                            ~ref_:
                              (Author.local
                                 "/properties/claims/items/properties/text")
                            () );
                        ( "items",
                          Author.schema ~description:"The text's items."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~ref_:(Author.ref Pdf_text_item.v)
                                 ())
                            () );
                        ( "claim",
                          Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/claims/items/properties/claim")
                            () );
                        ( "landed",
                          Author.schema
                            ~description:
                              "Where the renderer says the cited span ended: a \
                               page, and a point on the baseline of the line \
                               it ends on."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "page",
                                  Author.schema
                                    ~ref_:
                                      (Author.ref_at Pdf_coordinate.v
                                         "/properties/page")
                                    () );
                                ( "x",
                                  Author.schema
                                    ~ref_:
                                      (Author.ref_at Pdf_coordinate.v
                                         "/properties/x")
                                    () );
                                ( "y",
                                  Author.schema
                                    ~ref_:
                                      (Author.ref_at Pdf_coordinate.v
                                         "/properties/y")
                                    () );
                              ]
                            ~required:[ "page"; "x"; "y" ]
                            ~additional_properties:(Boolean_schema false) () );
                        ( "span",
                          Author.schema
                            ~any_of:
                              [
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/properties/span")
                                  ();
                                Author.schema ~type_:[ Null ] ();
                              ]
                            () );
                      ]
                    ~required:
                      [ "why"; "text"; "items"; "claim"; "landed"; "span" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "cases"; "claims"; "landing" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
