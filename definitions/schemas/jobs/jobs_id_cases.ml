open Xynolog_protocol_schema

let v =
  Author.table_schema "jobs" "id-cases"
    (Author.schema
       ~description:
         "definitions/tables/jobs/id_cases.ml: the id of a job somebody asks \
          for."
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
                        ( "requester",
                          Author.schema ~ref_:(Author.ref User_id.v) () );
                        ( "resourceId",
                          Author.schema ~ref_:(Author.ref Resource_id.v)
                            ~description:
                              "The resource the job is about: its \
                               `params.resourceId`."
                            () );
                        ( "key",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Job_create_command.v
                                 "/properties/key")
                            () );
                        ("id", Author.schema ~ref_:(Author.ref Job_id.v) ());
                      ]
                    ~required:[ "why"; "requester"; "resourceId"; "key"; "id" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
