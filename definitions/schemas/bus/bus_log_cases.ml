open Xynolog_protocol_schema

let v =
  Author.table_schema "bus" "log-cases"
    (Author.schema
       ~description:
         "definitions/tables/bus/log_cases.ml: what a bus log shows of a \
          payload: the value of every member named for a credential withheld."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "names",
             Author.schema ~description:"The names a credential goes by."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ~min_length:1 ())
               ~min_items:1 ~unique_items:true () );
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~description:
                      "A payload and what a log shows of it; a payload that is \
                       a channel's own names the channel."
                    ~type_:[ Object ]
                    ~properties:
                      [
                        ( "why",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Case_table.v
                                 "/properties/cases/items/properties/why")
                            () );
                        ( "channel",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Bus_frame.v "/properties/channel")
                            () );
                        ( "payload",
                          Author.schema
                            ~description:"A payload, which is an object."
                            ~type_:[ Object ]
                            ~additional_properties:
                              (Author.schema
                                 ~comment:
                                   "A member's value: JSON, as it is given."
                                 ())
                            () );
                        ( "shown",
                          Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/cases/items/properties/payload")
                            () );
                      ]
                    ~required:[ "why"; "payload"; "shown" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "names"; "cases" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
