open Xynolog_protocol_schema

let v =
  Author.table_schema "locales" "registry"
    (Author.schema
       ~description:
         "definitions/tables/locales/registry.ml: the languages Xynolog \
          supports."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "locales",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "code",
                          Author.schema
                            ~description:
                              "The language's code, which names its \
                               translation files and its place in a URL. It is \
                               one subtag, the first of every tag that names \
                               the language."
                            ~type_:[ String ] ~pattern:"^[a-z]+$" () );
                        ( "nativeName",
                          Author.schema
                            ~description:"What the language calls itself."
                            ~type_:[ String ] ~pattern:"\\S" () );
                        ( "englishName",
                          Author.schema
                            ~description:
                              "What a model is told a text is written in."
                            ~type_:[ String ] ~pattern:"\\S" () );
                      ]
                    ~required:[ "code"; "nativeName"; "englishName" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "locales" ]
       ~additional_properties:(Boolean_schema false) ())
