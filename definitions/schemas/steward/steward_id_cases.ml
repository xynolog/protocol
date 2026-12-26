open Xynolog_protocol_schema

let v =
  Author.table_schema "steward" "id-cases"
    (Author.schema
       ~description:
         "definitions/tables/steward/id_cases.ml: the id of a job a rule asks \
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
                        ( "rule",
                          Author.schema ~description:"The rule's name."
                            ~type_:[ String ] () );
                        ( "resourceId",
                          Author.schema ~ref_:(Author.ref Resource_id.v) () );
                        ( "checksum",
                          Author.schema
                            ~description:
                              "The checksum of the display's bytes whose text \
                               is asked for."
                            ~type_:[ String ]
                            ~pattern:("^" ^ Representation.checksum ^ "$")
                            () );
                        ( "number",
                          Author.schema
                            ~description:
                              "1 for the first time the thing is asked for, \
                               and one more each time after."
                            ~type_:[ Integer ] ~minimum:1.
                            ~maximum:9007199254740991. () );
                        ("id", Author.schema ~ref_:(Author.ref Job_id.v) ());
                      ]
                    ~required:
                      [
                        "why"; "rule"; "resourceId"; "checksum"; "number"; "id";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
