open Xynolog_protocol_schema

let v =
  Author.table_schema "archivist" "shard-cases"
    (Author.schema
       ~description:
         "definitions/tables/archivist/shard_cases.ml: the shard a key is \
          filed under."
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
                        ( "key",
                          Author.schema
                            ~description:
                              "The key: a resource id, a storage URI or a \
                               content checksum. It may be empty."
                            ~type_:[ String ] () );
                        ( "shard",
                          Author.schema
                            ~description:
                              "The two directory levels the key is filed \
                               under, `<ab>/<cd>`."
                            ~type_:[ String ]
                            ~pattern:"^[0-9a-f]{2}/[0-9a-f]{2}$" () );
                      ]
                    ~required:[ "why"; "key"; "shard" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
