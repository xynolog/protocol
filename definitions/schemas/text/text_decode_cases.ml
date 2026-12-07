open Xynolog_protocol_schema

let v =
  Author.table_schema "text" "decode-cases"
    (Author.schema
       ~description:
         "definitions/tables/text/decode_cases.ml: the text a resource's bytes \
          are, read by its content type, or what a reader refuses them for."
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
                        Author.schema ~title:"Text"
                          ~description:"Bytes read as text." ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "contentType",
                                Author.schema
                                  ~description:
                                    "The content type the bytes came with, as \
                                     it came."
                                  ~type_:[ String ] () );
                              ( "bytes",
                                Author.schema
                                  ~description:
                                    "Bytes in hexadecimal: two digits to a \
                                     byte, in lower case, and a space between \
                                     bytes."
                                  ~type_:[ String ]
                                  ~pattern:"^[0-9a-f]{2}( [0-9a-f]{2})*$" () );
                              ( "text",
                                Author.schema
                                  ~description:"The text the bytes are."
                                  ~type_:[ String ] () );
                            ]
                          ~required:[ "why"; "contentType"; "bytes"; "text" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"Refused"
                          ~description:"Bytes refused." ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "contentType",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/contentType")
                                  () );
                              ( "bytes",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/bytes")
                                  () );
                              ( "refused",
                                Author.schema
                                  ~description:
                                    "What the refusal names: the label of a \
                                     charset that is refused, or a media type \
                                     whose bytes are not its text."
                                  ~type_:[ String ] () );
                            ]
                          ~required:[ "why"; "contentType"; "bytes"; "refused" ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
