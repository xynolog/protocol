open Xynolog_protocol_schema

let v =
  Author.table_schema "smelter" "messages"
    (Author.schema
       ~description:
         "definitions/tables/smelter/messages.ml: the words of the messages \
          the Smelter logs that a reader relies on."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "logged",
             Author.schema
               ~description:
                 "Each message the Smelter logs that a reader of its output \
                  relies on."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~description:"The situation's name."
                            ~type_:[ String ] ~min_length:1
                            ~pattern:"^[a-z][a-z-]*[a-z]$" () );
                        ( "level",
                          Author.schema ~ref_:(Author.ref Log_level.v) () );
                        ( "situation",
                          Author.schema
                            ~description:
                              "When it is written, what fills each `{name}` of \
                               its fields, and what each fact it carries says."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "message",
                          Author.schema
                            ~description:"The line's message, word for word."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "fields",
                          Author.schema
                            ~description:
                              "The facts the line is logged with whose form is \
                               stated, by name: each a text whose `{name}` is \
                               filled as the row's `situation` says. A fact \
                               that is a number is its decimal digits."
                            ~type_:[ Object ]
                            ~additional_properties:
                              (Author.schema
                                 ~description:
                                   "The fact's value. A `{name}` in it is \
                                    filled with what the row's `situation` \
                                    names, and nothing else in it varies."
                                 ~type_:[ String ] ~min_length:1 ())
                            () );
                        ( "carries",
                          Author.schema
                            ~description:
                              "The facts the line is logged with beside \
                               `fields`, whose value the row's `situation` \
                               says and whose form is not stated. The line may \
                               carry others."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ String ]
                                 ~pattern:"^[a-z][A-Za-z]*$" ())
                            ~unique_items:true () );
                      ]
                    ~required:
                      [
                        "name";
                        "level";
                        "situation";
                        "message";
                        "fields";
                        "carries";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "logged" ]
       ~additional_properties:(Boolean_schema false) ())
