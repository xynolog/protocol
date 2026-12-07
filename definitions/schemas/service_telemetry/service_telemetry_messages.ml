open Xynolog_protocol_schema

let v =
  Author.table_schema "service-telemetry" "messages"
    (Author.schema
       ~description:
         "definitions/tables/service_telemetry/messages.ml: the words of the \
          messages more than one service logs that a reader relies on."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "services",
             Author.schema
               ~description:"The services that log every message of `logged`."
               ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~ref_:
                      (Author.ref_at Service_telemetry_telemetry.v
                         "/properties/spans/items/properties/services/items")
                    ())
               ~min_items:1 ~unique_items:true () );
           ( "logged",
             Author.schema
               ~description:"Each message every one of `services` logs."
               ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~ref_:
                      (Author.ref_at Smelter_messages.v
                         "/properties/logged/items")
                    ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "services"; "logged" ]
       ~additional_properties:(Boolean_schema false) ())
