open Xynolog_protocol_schema

let v =
  Author.table_schema "weaver" "messages"
    (Author.schema
       ~description:
         "definitions/tables/weaver/messages.ml: the words of the Weaver's \
          refusals to start, and of the messages it logs that a reader relies \
          on."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "boot",
             Author.schema
               ~description:
                 "Each refusal to start whose words are stated, written in \
                  definitions/tables/service_environment/boot_refusals.ml's \
                  `line`."
               ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~ref_:
                      (Author.ref_at Worker_messages.v "/properties/boot/items")
                    ())
               ~min_items:1 () );
           ( "logged",
             Author.schema
               ~description:
                 "Each message the Weaver logs that a reader of its output \
                  relies on."
               ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~ref_:
                      (Author.ref_at Smelter_messages.v
                         "/properties/logged/items")
                    ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "boot"; "logged" ]
       ~additional_properties:(Boolean_schema false) ())
