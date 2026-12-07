open Xynolog_protocol_schema

let v =
  Author.table_schema "json" "binary-cases"
    (Author.schema
       ~description:
         "definitions/tables/json/binary_cases.ml: the text a `Binary` member \
          is held as in JSON, the bytes it is read as, or that it is refused."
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
                            ~description:"A JSON text a `Binary` member holds."
                            ~type_:[ String ] () );
                        ( "bytes",
                          Author.schema
                            ~description:
                              "The bytes the text is read as, and is written \
                               from: two hexadecimal digits to a byte, in \
                               lower case, and a space between bytes. Null \
                               when the text is refused."
                            ~type_:[ String; Null ]
                            ~pattern:"^([0-9a-f]{2}( [0-9a-f]{2})*)?$" () );
                      ]
                    ~required:[ "why"; "text"; "bytes" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
