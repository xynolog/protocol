open Xynolog_protocol_schema

let v =
  Author.table_schema "principals" "kind-cases"
    (Author.schema
       ~description:
         "definitions/tables/principals/kind_cases.ml: the kind of principal a \
          DID names, read from the DID alone."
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
                        ( "did",
                          Author.schema
                            ~description:
                              "The DID read, which may be no DID at all."
                            ~type_:[ String ] () );
                        ( "kind",
                          Author.schema ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "person";
                                String_literal "software";
                              ]
                            () );
                      ]
                    ~required:[ "why"; "did"; "kind" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
