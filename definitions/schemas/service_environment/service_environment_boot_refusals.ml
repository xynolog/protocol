open Xynolog_protocol_schema

let v =
  Author.table_schema "service-environment" "boot-refusals"
    (Author.schema
       ~description:
         "definitions/tables/service_environment/boot_refusals.ml: what a \
          service writes when it refuses to start on its configuration \
          document or its environment."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "services",
             Author.schema ~description:"The services that refuse to start so."
               ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~ref_:
                      (Author.ref_at Service_telemetry_telemetry.v
                         "/properties/spans/items/properties/services/items")
                    ())
               ~min_items:1 ~unique_items:true () );
           ( "line",
             Author.schema
               ~description:
                 "The one line the service writes to stderr, its refusal in \
                  place of `{refusal}`, before it exits."
               ~type_:[ String ] ~min_length:1 () );
           ( "exitCode",
             Author.schema ~description:"The status it exits with."
               ~type_:[ Integer ] ~minimum:1. ~maximum:255. () );
           ( "refusals",
             Author.schema ~description:"Each refusal." ~type_:[ Array ]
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
                        ( "refusal",
                          Author.schema
                            ~description:
                              "Its text. A `{name}` in it is filled with what \
                               the row's `situation` names, and nothing else \
                               in it varies."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "name"; "situation"; "refusal" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "members",
             Author.schema
               ~description:
                 "Each line of the refusal `invalid`: one for each way the \
                  document is not its schema's."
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
                        ( "line",
                          Author.schema
                            ~description:
                              "The line, filled as the row's `situation` says."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "name"; "situation"; "line" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:
         [ "$comment"; "services"; "line"; "exitCode"; "refusals"; "members" ]
       ~additional_properties:(Boolean_schema false) ())
