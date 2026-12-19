open Xynolog_protocol_schema

let v =
  Author.table_schema "service-telemetry" "telemetry"
    (Author.schema
       ~description:
         "definitions/tables/service_telemetry/telemetry.ml: the telemetry \
          each Xynolog service exports over OTLP: its spans and metrics, the \
          services that export each, and the attributes each carries."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "sdk",
             Author.schema
               ~description:
                 "The services that reach the bus through an SDK, and for each \
                  the SDK transports it uses, or of a transport it uses part \
                  of, the rows it exports."
               ~type_:[ Object ]
               ~additional_properties:
                 (Author.schema
                    ~description:
                      "Transports of sdk-telemetry, by name, or rows of them, \
                       by name."
                    ~type_:[ Array ]
                    ~items:
                      (Author.schema ~type_:[ String ]
                         ~pattern:"^[a-z]+(\\.[a-z_]+)?$" ())
                    ~min_items:1 ~unique_items:true ())
               ~property_names:
                 (Author.schema
                    ~ref_:
                      (Author.local
                         "/properties/spans/items/properties/services/items")
                    ())
               () );
           ( "resource",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~description:
                      "An attribute of the resource the services' spans and \
                       metrics are exported under."
                    ~type_:[ Object ]
                    ~properties:
                      [
                        ( "key",
                          Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/spans/items/properties/attributes/items/properties/key")
                            () );
                        ( "services",
                          Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/spans/items/properties/services")
                            () );
                        ( "meaning",
                          Author.schema ~description:"What the attribute says."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "default",
                          Author.schema
                            ~description:
                              "Its value when nothing says another, with \
                               `{service}` the service's name."
                            ~type_:[ String ] ~pattern:"\\{service\\}" () );
                      ]
                    ~required:[ "key"; "services"; "meaning" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "spans",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema
                            ~description:
                              "The row's name; `{channel}` in it is the bus \
                               channel, and `{jobType}` the job's type."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "services",
                          Author.schema
                            ~description:"The services that export the row."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~description:"A Xynolog service, by its name."
                                 ~type_:[ String ]
                                 ~enum:
                                   [
                                     String_literal "archivist";
                                     String_literal "dispatcher";
                                     String_literal "gateway";
                                     String_literal "librarian";
                                     String_literal "smelter";
                                     String_literal "weaver";
                                     String_literal "worker";
                                   ]
                                 ())
                            ~min_items:1 ~unique_items:true () );
                        ( "kind",
                          Author.schema
                            ~description:"The span's kind, in OTLP's words."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "client";
                                String_literal "consumer";
                                String_literal "internal";
                                String_literal "producer";
                                String_literal "server";
                              ]
                            () );
                        ( "when",
                          Author.schema ~description:"When the row arrives."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "export";
                                String_literal "traffic";
                                String_literal "supervised";
                                String_literal "fatal";
                              ]
                            () );
                        ( "meaning",
                          Author.schema ~description:"What the row says."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "attributes",
                          Author.schema
                            ~description:"The attributes the span carries."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~description:"An attribute a row carries."
                                 ~type_:[ Object ]
                                 ~properties:
                                   [
                                     ( "key",
                                       Author.schema
                                         ~description:"The attribute's key."
                                         ~type_:[ String ]
                                         ~pattern:
                                           "^[a-z][a-z_]*(\\.[a-z][a-z_]*)*$"
                                         () );
                                     ( "only",
                                       Author.schema
                                         ~description:
                                           "When alone the attribute is \
                                            carried: a row's attribute without \
                                            it is carried every time."
                                         ~type_:[ String ] ~min_length:1 () );
                                     ( "values",
                                       Author.schema
                                         ~description:
                                           "The only values it carries, each \
                                            of the type it is carried as: a \
                                            string or a boolean."
                                         ~type_:[ Array ]
                                         ~items:
                                           (Author.schema
                                              ~one_of:
                                                [
                                                  Author.schema
                                                    ~type_:[ String ]
                                                    ~min_length:1 ();
                                                  Author.schema
                                                    ~type_:[ Boolean ] ();
                                                ]
                                              ())
                                         ~min_items:1 ~unique_items:true () );
                                   ]
                                 ~required:[ "key" ]
                                 ~additional_properties:(Boolean_schema false)
                                 ())
                            () );
                      ]
                    ~required:
                      [
                        "name";
                        "services";
                        "kind";
                        "when";
                        "meaning";
                        "attributes";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "metrics",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/spans/items/properties/name")
                            () );
                        ( "services",
                          Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/spans/items/properties/services")
                            () );
                        ( "instrument",
                          Author.schema ~description:"The metric's instrument."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "counter";
                                String_literal "up-down counter";
                                String_literal "gauge";
                                String_literal "histogram";
                              ]
                            () );
                        ( "unit",
                          Author.schema
                            ~description:
                              "What its values are in, as UCUM writes it: the \
                               unit the metric is exported with. Absent where \
                               its values count things, and it is exported \
                               with none."
                            ~type_:[ String ]
                            ~enum:
                              [
                                String_literal "ms";
                                String_literal "s";
                                String_literal "By";
                              ]
                            () );
                        ( "when",
                          Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/spans/items/properties/when")
                            () );
                        ( "planes",
                          Author.schema
                            ~description:
                              "The only signal planes a gateway row arrives on."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~ref_:
                                   (Author.ref_at Gateway_config.v
                                      "/properties/signal/properties/type")
                                 ())
                            ~min_items:1 ~unique_items:true () );
                        ( "meaning",
                          Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/spans/items/properties/meaning")
                            () );
                        ( "attributes",
                          Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/spans/items/properties/attributes")
                            () );
                      ]
                    ~required:
                      [
                        "name";
                        "services";
                        "instrument";
                        "when";
                        "meaning";
                        "attributes";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "sdk"; "resource"; "spans"; "metrics" ]
       ~additional_properties:(Boolean_schema false) ())
