open Xynolog_protocol_schema

let v =
  Author.table_schema "locales" "tag-cases"
    (Author.schema
       ~description:
         "definitions/tables/locales/tag_cases.ml: the language of the \
          registry that a language tag names."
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
                        ( "tag",
                          Author.schema
                            ~description:"The tag, as somebody stated it."
                            ~type_:[ String ] () );
                        ( "language",
                          Author.schema
                            ~description:
                              "The `code` of the language it names; null where \
                               it names none of the registry's."
                            ~type_:[ String; Null ] () );
                        ( "traditionalChinese",
                          Author.schema
                            ~description:
                              "Whether it names Chinese in traditional \
                               characters."
                            ~type_:[ Boolean ] () );
                      ]
                    ~required:[ "why"; "tag"; "language"; "traditionalChinese" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
