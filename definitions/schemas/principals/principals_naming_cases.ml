open Xynolog_protocol_schema

let v =
  Author.table_schema "principals" "naming-cases"
    (Author.schema
       ~description:
         "definitions/tables/principals/naming_cases.ml: how the principals a \
          reply mentions are named."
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
                        ( "reply",
                          Author.schema ~comment:"A reply, which is any JSON."
                            () );
                        ( "profiles",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Profiles_projection.v
                                 "/properties/profiles")
                            () );
                        ( "named",
                          Author.schema
                            ~comment:
                              "The reply with its principals named, which is \
                               any JSON."
                            () );
                      ]
                    ~required:[ "why"; "reply"; "profiles"; "named" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
