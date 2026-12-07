open Xynolog_protocol_schema

let v =
  Author.table_schema "client" "discovery-absent"
    (Author.schema
       ~description:
         "definitions/tables/client/discovery_absent.ml: why a client that \
          read a launcher's discovery document found no launcher."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "reasons",
             Author.schema
               ~description:
                 "Each reason, in DiscoveryAbsentReason's order, and what it \
                  means."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "reason",
                          Author.schema
                            ~ref_:(Author.ref Discovery_absent_reason.v)
                            () );
                        ( "docs",
                          Author.schema ~description:"What it is, in prose."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "reason"; "docs" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "reasons" ]
       ~additional_properties:(Boolean_schema false) ())
