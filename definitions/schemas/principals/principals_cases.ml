open Xynolog_protocol_schema

let v =
  Author.table_schema "principals" "cases"
    (Author.schema
       ~description:
         "definitions/tables/principals/cases.ml: the DID the gateway names a \
          person and an agent by."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "person",
             Author.schema
               ~description:
                 "How a person is named, with `{domain}` and `{subject}` where \
                  each goes."
               ~type_:[ String ] ~pattern:"\\S" () );
           ( "people",
             Author.schema ~description:"How a person is named, case by case."
               ~type_:[ Array ]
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
                        ( "domain",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Project_config.v
                                 "/properties/site/properties/domain")
                            () );
                        ( "subject",
                          Author.schema
                            ~description:
                              "The subject the principal's issuer asserted."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "did",
                          Author.schema ~ref_:(Author.ref Principal_did.v) () );
                      ]
                    ~required:[ "why"; "domain"; "subject"; "did" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "agent",
             Author.schema
               ~description:
                 "How an agent is named, with `{domain}` and `{subject}` where \
                  each goes."
               ~type_:[ String ] ~pattern:"\\S" () );
           ( "agents",
             Author.schema ~description:"How an agent is named, case by case."
               ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~ref_:(Author.local "/properties/people/items")
                    ())
               ~min_items:1 () );
         ]
       ~required:[ "person"; "people"; "agent"; "agents" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
