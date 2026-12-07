open Xynolog_protocol_schema

let v =
  Author.table_schema "client" "connection-states"
    (Author.schema
       ~description:
         "definitions/tables/client/connection_states.ml: where a client's \
          stream can be, and where it can move from each."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "states",
             Author.schema
               ~description:
                 "Each state, in ConnectionState's order, what it means, and \
                  the states it can move to."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "state",
                          Author.schema ~ref_:(Author.ref Connection_state.v) ()
                        );
                        ( "meaning",
                          Author.schema
                            ~description:"What the state is, in prose."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "moves",
                          Author.schema
                            ~description:
                              "The states it can move to, in ConnectionState's \
                               order; none for a terminal state."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema
                                 ~ref_:(Author.ref Connection_state.v)
                                 ())
                            ~unique_items:true () );
                      ]
                    ~required:[ "state"; "meaning"; "moves" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "states" ]
       ~additional_properties:(Boolean_schema false) ())
