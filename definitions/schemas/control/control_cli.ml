open Xynolog_protocol_schema

let v =
  Author.table_schema "control" "cli"
    (Author.schema
       ~description:
         "definitions/tables/control/cli.ml: every option of the launcher \
          commands the control API covers, and what it is in the API."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "commands",
             Author.schema ~description:"Each command, by its name."
               ~type_:[ Object ]
               ~additional_properties:
                 (Author.schema ~description:"A command." ~type_:[ Object ]
                    ~properties:
                      [
                        ( "parser",
                          Author.schema
                            ~description:
                              "The Go function in cli/internal/launcher whose \
                               switch reads the command's options."
                            ~type_:[ String ] ~pattern:"^[A-Za-z]+$" () );
                        ( "method",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Control_methods.v
                                 "/properties/methods/items/properties/name")
                            () );
                        ( "positionals",
                          Author.schema
                            ~description:
                              "The command's operands, which no switch reads \
                               by name."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~one_of:
                                   [
                                     Author.schema ~title:"Fields"
                                       ~description:
                                         "An operand that becomes params \
                                          fields."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "name",
                                             Author.schema
                                               ~description:
                                                 "The operand, as its usage \
                                                  writes it."
                                               ~type_:[ String ] ~min_length:1
                                               () );
                                           ( "fields",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/commands/additionalProperties/properties/flags/additionalProperties/oneOf/0/properties/fields")
                                               () );
                                         ]
                                       ~required:[ "name"; "fields" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"CliOnly"
                                       ~description:
                                         "An operand the API has no place for."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "name",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/commands/additionalProperties/properties/positionals/items/oneOf/0/properties/name")
                                               () );
                                           ( "cliOnly",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/commands/additionalProperties/properties/flags/additionalProperties/oneOf/2/properties/cliOnly")
                                               () );
                                         ]
                                       ~required:[ "name"; "cliOnly" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                   ]
                                 ())
                            ~min_items:1 () );
                        ( "flags",
                          Author.schema ~description:"Each option, by its flag."
                            ~type_:[ Object ]
                            ~additional_properties:
                              (Author.schema
                                 ~one_of:
                                   [
                                     Author.schema ~title:"Fields"
                                       ~description:
                                         "An option that becomes params fields."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "fields",
                                             Author.schema
                                               ~description:
                                                 "The params fields it \
                                                  becomes, each \
                                                  `<method>.<field path>`."
                                               ~type_:[ Array ]
                                               ~items:
                                                 (Author.schema
                                                    ~type_:[ String ]
                                                    ~pattern:
                                                      "^[a-z][A-Za-z]*(\\.[a-z][A-Za-z]*)+$"
                                                    ())
                                               ~min_items:1 ~unique_items:true
                                               () );
                                           ( "notes",
                                             Author.schema
                                               ~description:
                                                 "What else a reader of the \
                                                  row must know."
                                               ~type_:[ String ] ~min_length:1
                                               () );
                                         ]
                                       ~required:[ "fields" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"Method"
                                       ~description:
                                         "An option that selects a method."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "method",
                                             Author.schema
                                               ~ref_:
                                                 (Author.ref_at
                                                    Control_methods.v
                                                    "/properties/methods/items/properties/name")
                                               () );
                                         ]
                                       ~required:[ "method" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                     Author.schema ~title:"CliOnly"
                                       ~description:
                                         "An option the API has no place for."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "cliOnly",
                                             Author.schema
                                               ~description:
                                                 "Why it has no place in the \
                                                  API."
                                               ~type_:[ String ] ~min_length:1
                                               () );
                                         ]
                                       ~required:[ "cliOnly" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ();
                                   ]
                                 ())
                            () );
                      ]
                    ~required:[ "parser"; "method"; "flags" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "$comment"; "commands" ]
       ~additional_properties:(Boolean_schema false) ())
