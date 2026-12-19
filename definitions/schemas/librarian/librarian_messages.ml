open Xynolog_protocol_schema

let v =
  Author.table_schema "librarian" "messages"
    (Author.schema
       ~description:
         "definitions/tables/librarian/messages.ml: the words of a Librarian's \
          refusals to start on its document or its environment, and of the \
          messages it logs that a reader relies on."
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
                 "Each refusal to start on its document or its environment, \
                  written in \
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
                 "Each message the Librarian logs that a reader of its output \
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
