open Xynolog_protocol_schema

let v =
  Author.table_schema "text" "encoding-cases"
    (Author.schema
       ~description:
         "definitions/tables/text/encoding_cases.ml: every label of the \
          Encoding Standard, the encoding it names, and what a reader does \
          with bytes said to be in it."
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
                        Author.schema ~title:"EveryByte"
                          ~description:
                            "A single-byte encoding, read byte by byte."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "encoding",
                                Author.schema
                                  ~description:
                                    "The encoding, by its name in lower case."
                                  ~type_:[ String ] ~pattern:"^[^\\sA-Z]+$" ()
                              );
                              ( "labels",
                                Author.schema
                                  ~description:
                                    "Its labels, in lower case, its name among \
                                     them."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ String ]
                                       ~pattern:"^[^\\sA-Z]+$" ())
                                  ~min_items:1 ~unique_items:true () );
                              ( "everyByte",
                                Author.schema
                                  ~description:
                                    "The text the 256 bytes 00 to ff are, in \
                                     that order: one character to a byte."
                                  ~type_:[ String ] ~min_length:256
                                  ~max_length:256 () );
                            ]
                          ~required:[ "encoding"; "labels"; "everyByte" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"Bytes"
                          ~description:
                            "An encoding read in it, by some bytes and the \
                             text they are."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "encoding",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/encoding")
                                  () );
                              ( "labels",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/labels")
                                  () );
                              ( "bytes",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Text_decode_cases.v
                                       "/properties/cases/items/oneOf/0/properties/bytes")
                                  () );
                              ( "text",
                                Author.schema
                                  ~description:"The text the bytes are."
                                  ~type_:[ String ] () );
                            ]
                          ~required:[ "encoding"; "labels"; "bytes"; "text" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"Refused"
                          ~description:
                            "An encoding whose every label a reader refuses, \
                             whatever the bytes are."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "encoding",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/encoding")
                                  () );
                              ( "labels",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/labels")
                                  () );
                              ( "refused",
                                Author.schema ~type_:[ Boolean ]
                                  ~enum:[ Bool_literal true ] () );
                            ]
                          ~required:[ "encoding"; "labels"; "refused" ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
