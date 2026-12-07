open Xynolog_protocol_schema

let v =
  Author.table_schema "sdk-telemetry" "telemetry"
    (Author.schema
       ~description:
         "definitions/tables/sdk_telemetry/telemetry.ml: the telemetry a \
          Xynolog SDK's transports export over OTLP: its spans and metrics, \
          the transport each comes from, and the attributes each carries."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "spans",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "name",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Service_telemetry_telemetry.v
                                 "/properties/spans/items/properties/name")
                            () );
                        ( "transport",
                          Author.schema
                            ~description:
                              "The transport the row comes from: `bus`, the \
                               stream and emits; `content`, uploads and reads."
                            ~type_:[ String ]
                            ~enum:
                              [ String_literal "bus"; String_literal "content" ]
                            () );
                        ( "kind",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Service_telemetry_telemetry.v
                                 "/properties/spans/items/properties/kind")
                            () );
                        ( "meaning",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Service_telemetry_telemetry.v
                                 "/properties/spans/items/properties/meaning")
                            () );
                        ( "attributes",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Service_telemetry_telemetry.v
                                 "/properties/spans/items/properties/attributes")
                            () );
                      ]
                    ~required:
                      [ "name"; "transport"; "kind"; "meaning"; "attributes" ]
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
                              (Author.ref_at Service_telemetry_telemetry.v
                                 "/properties/spans/items/properties/name")
                            () );
                        ( "transport",
                          Author.schema
                            ~ref_:
                              (Author.local
                                 "/properties/spans/items/properties/transport")
                            () );
                        ( "instrument",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Service_telemetry_telemetry.v
                                 "/properties/metrics/items/properties/instrument")
                            () );
                        ( "meaning",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Service_telemetry_telemetry.v
                                 "/properties/spans/items/properties/meaning")
                            () );
                        ( "attributes",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Service_telemetry_telemetry.v
                                 "/properties/spans/items/properties/attributes")
                            () );
                      ]
                    ~required:
                      [
                        "name";
                        "transport";
                        "instrument";
                        "meaning";
                        "attributes";
                      ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "spans"; "metrics" ]
       ~additional_properties:(Boolean_schema false) ())
