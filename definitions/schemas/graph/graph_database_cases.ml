open Xynolog_protocol_schema

let v =
  Author.table_schema "graph" "database-cases"
    (Author.schema
       ~description:
         "definitions/tables/graph/database_cases.ml: the database of a graph \
          store that holds a knowledge base's graph."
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
                        ("kb", Author.schema ~ref_:(Author.ref Kb_did.v) ());
                        ( "database",
                          Author.schema ~description:"The database's name."
                            ~type_:[ String ] ~pattern:"^kb-[0-9a-f]{60}$" () );
                      ]
                    ~required:[ "why"; "kb"; "database" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
