open Xynolog_protocol_schema

let v =
  Author.table_schema "bus" "event-id-cases"
    (Author.schema
       ~description:
         "definitions/tables/bus/event_id_cases.ml: the id a `bus-event` \
          message carries for each frame."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "why",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Case_table.v
                                 "/properties/cases/items/properties/why")
                            () );
                        ( "frame",
                          Author.schema ~ref_:(Author.ref Bus_frame.v) () );
                        ( "id",
                          Author.schema
                            ~description:
                              "Its id: the persisted id it is, the reply id it \
                               is, or an ephemeral one."
                            ~one_of:
                              [
                                Author.schema ~title:"Persisted"
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "persisted",
                                        Author.schema
                                          ~ref_:
                                            (Author.ref Persisted_event_id.v)
                                          () );
                                    ]
                                  ~required:[ "persisted" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                                Author.schema ~title:"Reply" ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "reply",
                                        Author.schema
                                          ~ref_:(Author.ref Reply_event_id.v)
                                          () );
                                    ]
                                  ~required:[ "reply" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                                Author.schema ~title:"Ephemeral"
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "ephemeral",
                                        Author.schema ~type_:[ Boolean ]
                                          ~enum:[ Bool_literal true ] () );
                                    ]
                                  ~required:[ "ephemeral" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                              ]
                            () );
                      ]
                    ~required:[ "why"; "frame"; "id" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "$comment"; "cases" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
