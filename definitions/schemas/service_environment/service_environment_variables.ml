open Xynolog_protocol_schema

let v =
  Author.table_schema "service-environment" "variables"
    (Author.schema
       ~description:
         "definitions/tables/service_environment/variables.ml: every \
          environment variable a Xynolog service reads, beside its \
          configuration document."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "variables",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema ~description:"The variable's name."
                            ~type_:[ String ] ~pattern:"^[A-Z_][A-Z0-9_]*$" ()
                        );
                        ( "services",
                          Author.schema
                            ~description:"The services that read it."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~ref_:
                                   (Author.ref_at Service_telemetry_telemetry.v
                                      "/properties/spans/items/properties/services/items")
                                 ())
                            ~min_items:1 ~unique_items:true () );
                        ( "readBy",
                          Author.schema
                            ~description:
                              "What reads it: the service's own code, or the \
                               OpenTelemetry SDK."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "service";
                                String_literal "opentelemetry";
                              ]
                            () );
                        ( "sdk",
                          Author.schema
                            ~description:
                              "Whether every Xynolog SDK reads it, in every \
                               process it runs in."
                            ~type_:[ Boolean ] () );
                        ( "providedBy",
                          Author.schema
                            ~description:
                              "What sets it where the launcher runs the \
                               service."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "launcher";
                                String_literal "image";
                                String_literal "operator";
                              ]
                            () );
                        ( "required",
                          Author.schema
                            ~description:
                              "Whether the service refuses to start without it."
                            ~type_:[ Boolean ] () );
                        ( "effect",
                          Author.schema ~description:"What it does."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:
                      [
                        "name";
                        "services";
                        "readBy";
                        "sdk";
                        "providedBy";
                        "required";
                        "effect";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "variables" ]
       ~additional_properties:(Boolean_schema false) ())
