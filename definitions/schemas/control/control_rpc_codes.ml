open Xynolog_protocol_schema

let v =
  Author.table_schema "control" "rpc-codes"
    (Author.schema
       ~description:
         "definitions/tables/control/rpc_codes.ml: the JSON-RPC error codes \
          the control API answers with."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "codes",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "number",
                          Author.schema
                            ~description:"The JSON-RPC error's code."
                            ~type_:[ Integer ] ~minimum:(-9007199254740991.)
                            ~maximum:9007199254740991. () );
                        ( "name",
                          Author.schema
                            ~description:"Its name, as every SDK names it."
                            ~type_:[ String ] ~pattern:"^[a-z]+(-[a-z]+)*$" ()
                        );
                        ( "docs",
                          Author.schema
                            ~description:
                              "When the launcher answers with it, in prose, by \
                               the contract's rules."
                            ~type_:[ String ] ~pattern:"\\S" () );
                        ( "data",
                          Author.schema ~ref_:(Author.ref Error_data.v)
                            ~description:
                              "The data every answer under it carries, \
                               whatever failed."
                            () );
                      ]
                    ~required:[ "number"; "name"; "docs" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "codes" ]
       ~additional_properties:(Boolean_schema false) ())
