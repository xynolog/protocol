open Xynolog_protocol_schema

let v =
  Author.table_schema "worker" "extraction-cases"
    (Author.schema
       ~description:
         "definitions/tables/worker/extraction_cases.ml: what deriving a PDF's \
          text comes to, document by document."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "fixtures",
             Author.schema
               ~description:
                 "The directory the fixtures are in, from the root of the \
                  repository."
               ~type_:[ String ] ~min_length:1 () );
           ( "heldBeside",
             Author.schema
               ~description:
                 "The fixtures no case names, by what each is: `encrypted` \
                  asks for a password, `legibleScan` is a scan whose pixels \
                  are words in English, and `legibleGermanScan` is one whose \
                  pixels are words in German. Whoever runs the table holds a \
                  case of each beside it."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "encrypted",
                     Author.schema
                       ~ref_:
                         (Author.local
                            "/properties/cases/items/oneOf/0/properties/fixture")
                       () );
                   ( "legibleScan",
                     Author.schema
                       ~ref_:
                         (Author.local
                            "/properties/cases/items/oneOf/0/properties/fixture")
                       () );
                   ( "legibleGermanScan",
                     Author.schema
                       ~ref_:
                         (Author.local
                            "/properties/cases/items/oneOf/0/properties/fixture")
                       () );
                 ]
               ~required:[ "encrypted"; "legibleScan"; "legibleGermanScan" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "largestPdfBytes",
             Author.schema ~description:"The most bytes a document is read of."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ( "largestTextWords",
             Author.schema
               ~description:
                 "The most words a document's text has, each an entry of \
                  `words` in the `lines` of a PageAnchoredText."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ( "largestTextCharacters",
             Author.schema
               ~description:
                 "The most characters a document's text has, in Unicode code \
                  points, as its offsets count them."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~one_of:
                      [
                        Author.schema ~title:"Read"
                          ~description:"A document whose text is read."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "fixture",
                                Author.schema
                                  ~description:
                                    "A file in the directory `fixtures`."
                                  ~type_:[ String ]
                                  ~pattern:"^[a-z0-9-]+\\.pdf$" () );
                              ( "language",
                                Author.schema
                                  ~description:
                                    "The language tag the resource states; a \
                                     case without it is of one that states \
                                     none."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "pdfClass",
                                Author.schema
                                  ~description:
                                    "The class the document is sorted into."
                                  ~type_:[ String ]
                                  ~enum:
                                    [
                                      String_literal "A";
                                      String_literal "B";
                                      String_literal "C";
                                      String_literal "D";
                                      String_literal "E";
                                    ]
                                  () );
                              ( "method",
                                Author.schema
                                  ~ref_:(Author.ref Extraction_method.v)
                                  () );
                              ( "pagesWithItems",
                                Author.schema
                                  ~description:
                                    "How many pages have a run of the text \
                                     placed on them."
                                  ~type_:[ Integer ] ~minimum:0.
                                  ~maximum:9007199254740991. () );
                              ( "words",
                                Author.schema ~description:"Words the text has."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ String ]
                                       ~min_length:1 ())
                                  () );
                              ( "onPage",
                                Author.schema
                                  ~description:
                                    "The page an item with each word is on, by \
                                     the word."
                                  ~type_:[ Object ]
                                  ~additional_properties:
                                    (Author.schema ~type_:[ Integer ]
                                       ~minimum:1. ~maximum:9007199254740991. ())
                                  () );
                              ( "absent",
                                Author.schema
                                  ~description:"Strings the text has not."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ String ]
                                       ~min_length:1 ())
                                  () );
                              ( "rows",
                                Author.schema
                                  ~description:
                                    "A grid's rows, each its cells in order."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ Array ]
                                       ~items:
                                         (Author.schema ~type_:[ String ] ())
                                       ())
                                  () );
                              ( "unreadPages",
                                Author.schema
                                  ~description:
                                    "The pages nothing was read from."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ Integer ]
                                       ~minimum:1. ~maximum:9007199254740991. ())
                                  () );
                            ]
                          ~required:
                            [
                              "why";
                              "fixture";
                              "pdfClass";
                              "method";
                              "pagesWithItems";
                              "words";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"FileDeclined"
                          ~description:"A file that is declined."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "fixture",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/fixture")
                                  () );
                              ( "language",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/language")
                                  () );
                              ( "declined",
                                Author.schema
                                  ~ref_:
                                    (Author.ref Extraction_declined_reason.v)
                                  () );
                            ]
                          ~required:[ "why"; "fixture"; "declined" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"BytesDeclined"
                          ~description:
                            "A document that is no file, which is declined."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "bytes",
                                Author.schema
                                  ~one_of:
                                    [
                                      Author.schema ~title:"Utf8"
                                        ~type_:[ Object ]
                                        ~properties:
                                          [
                                            ( "utf8",
                                              Author.schema
                                                ~description:
                                                  "A text whose UTF-8 bytes \
                                                   are the document."
                                                ~type_:[ String ] () );
                                          ]
                                        ~required:[ "utf8" ]
                                        ~additional_properties:
                                          (Boolean_schema false) ();
                                      Author.schema ~title:"Length"
                                        ~type_:[ Object ]
                                        ~properties:
                                          [
                                            ( "length",
                                              Author.schema
                                                ~description:
                                                  "A document of this many \
                                                   bytes, whatever they are."
                                                ~type_:[ Integer ] ~minimum:0.
                                                ~maximum:9007199254740991. () );
                                          ]
                                        ~required:[ "length" ]
                                        ~additional_properties:
                                          (Boolean_schema false) ();
                                    ]
                                  () );
                              ( "declined",
                                Author.schema
                                  ~ref_:
                                    (Author.ref Extraction_declined_reason.v)
                                  () );
                            ]
                          ~required:[ "why"; "bytes"; "declined" ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               () );
         ]
       ~required:
         [
           "fixtures";
           "heldBeside";
           "largestPdfBytes";
           "largestTextWords";
           "largestTextCharacters";
           "cases";
         ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
