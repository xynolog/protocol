open Xynolog_protocol_schema

let v =
  Author.table_schema "client" "option-defaults"
    (Author.schema
       ~description:
         "definitions/tables/client/option_defaults.ml: what a public option \
          of a Xynolog client is when its caller leaves it out, where the \
          client, not the service, decides."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "defaults",
             Author.schema ~description:"Each default, once." ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "method",
                          Author.schema
                            ~description:
                              "What takes the option, as \
                               definitions/tables/client/surface.ml names it: \
                               a namespace's method, or a module's function, \
                               the two joined by a dot."
                            ~type_:[ String ]
                            ~pattern:"^[a-z][A-Za-z]*\\.[a-z][A-Za-z]*$" () );
                        ( "parameter",
                          Author.schema
                            ~description:
                              "The parameter it is, or the parameter whose \
                               member it is."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "option",
                          Author.schema
                            ~description:
                              "The member of the parameter it is, where the \
                               parameter is an object of options. Absent: the \
                               parameter itself."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "value",
                          Author.schema
                            ~comment:
                              "What the client takes when the caller leaves it \
                               out: JSON, of the option's schema."
                            () );
                        ( "schema",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Client_surface.v
                                 "/properties/namespaces/items/properties/methods/items/properties/parameters/items/oneOf/0/properties/schema")
                            () );
                        ( "sends",
                          Author.schema
                            ~description:
                              "Where in the request the method sends it, as a \
                               JSON Pointer into a case's `sends`. Absent: the \
                               option is not sent, and only changes what the \
                               client does."
                            ~type_:[ String ] ~pattern:"^(/[A-Za-z]+)+$" () );
                        ( "docs",
                          Author.schema
                            ~description:"What the option is, in prose."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "method"; "parameter"; "value"; "docs" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "defaults" ]
       ~additional_properties:(Boolean_schema false) ())
