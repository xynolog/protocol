open Xynolog_protocol_schema

let v =
  Author.table_schema "json" "number-cases"
    (Author.schema
       ~description:
         "definitions/tables/json/number_cases.ml: the text a `number` member \
          is written as, for the text it was read as."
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
                        ( "read",
                          Author.schema
                            ~description:
                              "A JSON number as a member states it: its text, \
                               as JSON's grammar writes one."
                            ~type_:[ String ]
                            ~pattern:
                              "^-?(0|[1-9][0-9]*)(\\.[0-9]+)?([eE][+-]?[0-9]+)?$"
                            () );
                        ( "written",
                          Author.schema
                            ~description:
                              "The text the member is written as: the double \
                               nearest `read`, as ECMA-262's Number::toString \
                               writes it."
                            ~type_:[ String ]
                            ~pattern:
                              "^-?(0|[1-9][0-9]*)(\\.[0-9]*[1-9])?(e[+-][1-9][0-9]*)?$"
                            () );
                      ]
                    ~required:[ "why"; "read"; "written" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
