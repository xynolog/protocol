open Xynolog_protocol_schema

let v =
  Author.table_schema "control" "service-groups"
    (Author.schema
       ~description:
         "definitions/tables/control/service_groups.ml: each service group's \
          roles."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "groups",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "group",
                          Author.schema
                            ~ref_:(Author.ref Service_group.v)
                            ~description:"The group." () );
                        ( "roles",
                          Author.schema
                            ~description:
                              "Its roles, in the order status reads them."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~ref_:(Author.ref Service_role.v)
                                 ())
                            ~min_items:1 ~unique_items:true () );
                      ]
                    ~required:[ "group"; "roles" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "groups" ]
       ~additional_properties:(Boolean_schema false) ())
