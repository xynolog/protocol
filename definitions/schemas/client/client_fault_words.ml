open Xynolog_protocol_schema

let v =
  Author.table_schema "client" "fault-words"
    (Author.schema
       ~description:
         "definitions/tables/client/fault_words.ml: the words every SDK says a \
          value's first fault in."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "faults",
             Author.schema
               ~description:
                 "Each kind of fault a value has, and what is said of one: in \
                  FrameRefusalReason's order, a member's before the value's \
                  own."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ( "reason",
                          Author.schema
                            ~ref_:(Author.ref Frame_refusal_reason.v)
                            () );
                        ( "ofMember",
                          Author.schema
                            ~description:
                              "Whether the fault is of a member, which its way \
                               names. `false`: it is of the value itself, \
                               whose way is empty."
                            ~type_:[ Boolean ] () );
                        ( "situation",
                          Author.schema
                            ~description:
                              "Which fault it is, and what fills each `{name}` \
                               of its words."
                            ~type_:[ String ] ~min_length:1 () );
                        ( "said",
                          Author.schema
                            ~description:
                              "What is said of it. A `{name}` in it is filled \
                               with what the row's `situation` names, and \
                               nothing else in it varies."
                            ~type_:[ String ] ~min_length:1 () );
                      ]
                    ~required:[ "reason"; "ofMember"; "situation"; "said" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "faults" ]
       ~additional_properties:(Boolean_schema false) ())
