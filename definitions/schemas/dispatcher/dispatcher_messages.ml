open Xynolog_protocol_schema

let v =
  Author.table_schema "dispatcher" "messages"
    (Author.schema
       ~description:
         "definitions/tables/dispatcher/messages.ml: the words of the \
          dispatcher's own refusals, and of the errors it writes into a job."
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
                 "Each refusal the dispatcher makes itself, on the operation's \
                  failure channel."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~description:"The situation's name."
                            ~type_:[ String ] ~min_length:1
                            ~pattern:"^[a-z][a-z-]*[a-z]$" () );
                        ( "operations",
                          Author.schema
                            ~description:
                              "The operations it refuses: requests of \
                               definitions/tables/bus/registry.ml's operations \
                               that the dispatcher answers."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ String ]
                                 ~pattern:"^job:[a-z][a-z-]*[a-z]$" ())
                            ~min_items:1 ~unique_items:true () );
                        ( "code",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Command_error.v "/properties/code")
                            () );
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
                    ~required:[ "name"; "operations"; "situation"; "message" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "errors",
             Author.schema
               ~description:
                 "Each error the dispatcher ends a job with in words of its \
                  own."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~description:"The situation's name."
                            ~type_:[ String ] ~min_length:1
                            ~pattern:"^[a-z][a-z-]*[a-z]$" () );
                        ( "situation",
                          Author.schema
                            ~description:
                              "When it is written, and what fills each \
                               `{name}` of its text."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "error",
                          Author.schema
                            ~description:
                              "The `error` it writes into the job. A `{name}` \
                               in it is filled with what the row's `situation` \
                               names, and nothing else in it varies."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "failureClass",
                          Author.schema ~ref_:(Author.ref Failure_class.v) () );
                      ]
                    ~required:[ "name"; "situation"; "error"; "failureClass" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "refusals"; "errors" ]
       ~additional_properties:(Boolean_schema false) ())
