open Xynolog_protocol_schema

let v =
  Author.table_schema "weaver" "folded"
    (Author.schema
       ~description:
         "definitions/tables/weaver/folded.ml: the events of the record a \
          Weaver's fold applies."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "follows",
             Author.schema
               ~description:
                 "The streams of the record a Weaver follows, by what they are \
                  of: every stream of each kind named."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:Bus_registry.stream_kind ())
               ~min_items:1 ~unique_items:true () );
           ( "events",
             Author.schema ~description:"Each event the Weaver's fold applies."
               ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~description:
                      "A recorded event of definitions/tables/bus/registry.ml, \
                       by its channel's name."
                    ~type_:[ String ] ~pattern:"^[a-z]+:[a-z]+(-[a-z]+)*$" ())
               ~min_items:1 ~unique_items:true () );
         ]
       ~required:[ "$comment"; "follows"; "events" ]
       ~additional_properties:(Boolean_schema false) ())
