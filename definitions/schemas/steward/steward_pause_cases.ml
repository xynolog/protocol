open Xynolog_protocol_schema

let closed ?description properties required =
  Author.schema ?description ~type_:[ Object ] ~properties ~required
    ~additional_properties:(Boolean_schema false) ()

let rule description = Author.schema ~description ~type_:[ String ] ()

let job =
  closed ~description:"A job the queue has, by what a pause is told from."
    [
      ( "rule",
        rule
          "The name of the rule that asked for it. Absent where somebody did."
      );
      ("status", Job.status);
      ( "stopAsked",
        Author.schema
          ~description:"Stated where it holds a `cancelRequestedBy`."
          ~type_:[ Boolean ] ~enum:[ Bool_literal true ] () );
      ( "completedAt",
        Author.schema
          ~description:
            "When it ended, an ISO 8601 instant. Absent where it has not."
          ~type_:[ String ] () );
      ("failureClass", Author.schema ~ref_:(Author.ref Failure_class.v) ());
    ]
    [ "status" ]

let v =
  Author.table_schema "steward" "pause-cases"
    (Author.schema
       ~description:
         "definitions/tables/steward/pause_cases.ml: how much each rule asks \
          for at a look at everything."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (closed
                    [
                      ( "why",
                        Author.schema
                          ~ref_:
                            (Author.ref_at Case_table.v
                               "/properties/cases/items/properties/why")
                          () );
                      ( "queue",
                        Author.schema
                          ~description:"Every job it has, in no order."
                          ~type_:[ Array ] ~items:job () );
                      ( "rules",
                        Author.schema ~description:"Every rule, in no order."
                          ~type_:[ Array ]
                          ~items:
                            (closed
                               [
                                 ("rule", rule "Its name.");
                                 ( "asksFor",
                                   Author.schema
                                     ~description:
                                       "`everything` that is due, where it \
                                        does not pause. Where it does, `one` \
                                        thing, or `nothing` while a job of its \
                                        is open."
                                     ~type_:[ String ]
                                     ~enum:
                                       [
                                         String_literal "everything";
                                         String_literal "one";
                                         String_literal "nothing";
                                       ]
                                     () );
                               ]
                               [ "rule"; "asksFor" ])
                          () );
                    ]
                    [ "why"; "queue"; "rules" ])
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
