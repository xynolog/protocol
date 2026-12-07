open Xynolog_protocol_schema

let v =
  Author.table_schema "librarian" "answer-formats"
    (Author.schema
       ~description:
         "definitions/tables/librarian/answer_formats.ml: the element of the \
          array each prompt that asks for elements asks a model for."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "formats",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema
                            ~description:
                              "A prompt that asks for elements, as \
                               definitions/tables/librarian/prompt_cases.ml's \
                               `elements` names it."
                            ~type_:[ String ] ~pattern:"^[a-z]+(-[a-z]+)*$" ()
                        );
                        ( "about",
                          Author.schema
                            ~description:"What an element is, in prose."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "element",
                          Author.schema ~ref_:(Author.ref Json_schema.v)
                            ~description:
                              "The JSON Schema of one element of the answer."
                            () );
                      ]
                    ~required:[ "name"; "about"; "element" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "formats" ]
       ~additional_properties:(Boolean_schema false) ())
