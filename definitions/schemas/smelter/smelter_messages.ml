open Xynolog_protocol_schema

let v =
  Author.table_schema "smelter" "messages"
    (Author.schema
       ~description:
         "definitions/tables/smelter/messages.ml: the words of the Smelter's \
          refusals, and of the messages it logs that a reader relies on."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "refusals",
             Author.schema
               ~description:
                 "Each refusal of an operation, on the operation's failure \
                  channel."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~description:"The situation's name."
                            ~type_:[ String ] ~min_length:1
                            ~pattern:"^[a-z][a-z-]*[a-z]$" () );
                        ( "operation",
                          Author.schema
                            ~description:
                              "The operation it refuses: a request of \
                               definitions/tables/bus/registry.ml's operations \
                               that the Smelter answers."
                            ~type_:[ String ]
                            ~pattern:"^[a-z]+:[a-z][a-z-]*[a-z]$" () );
                        ( "situation",
                          Author.schema
                            ~description:
                              "When it is written, and what fills each \
                               `{name}` of its text."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "message",
                          Author.schema
                            ~description:
                              "The failure's `message`. A `{name}` in it is \
                               filled with what the row's `situation` names, \
                               and nothing else in it varies."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "name"; "operation"; "situation"; "message" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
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
       ~required:[ "$comment"; "refusals"; "logged" ]
       ~additional_properties:(Boolean_schema false) ())
