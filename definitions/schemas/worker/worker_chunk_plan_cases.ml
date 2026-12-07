open Xynolog_protocol_schema

let v =
  Author.table_schema "worker" "chunk-plan-cases"
    (Author.schema
       ~description:
         "definitions/tables/worker/chunk_plan_cases.ml: the budget a unit \
          opens with, the step that sizes the next piece, the walk over a \
          text, and the descent into a piece whose reply failed."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "sizing",
             Author.schema ~description:"The four numbers of the step."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "growBelow",
                     Author.schema
                       ~description:
                         "A share of the output budget under which the next \
                          piece grows."
                       ~type_:[ Number ] () );
                   ( "shrinkAbove",
                     Author.schema
                       ~description:
                         "A share of the output budget over which the next \
                          piece shrinks."
                       ~type_:[ Number ] () );
                   ( "growFactor",
                     Author.schema
                       ~description:"What a piece that grows is multiplied by."
                       ~type_:[ Number ] () );
                   ( "shrinkFactor",
                     Author.schema
                       ~description:
                         "What a piece that shrinks is multiplied by."
                       ~type_:[ Number ] () );
                 ]
               ~required:
                 [ "growBelow"; "shrinkAbove"; "growFactor"; "shrinkFactor" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~one_of:
                      [
                        Author.schema ~title:"Budget"
                          ~description:"A budget a unit opens with."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "kind",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "budget" ]
                                  () );
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "limits",
                                Author.schema
                                  ~description:"The provider's limits."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "contextTokens",
                                        Author.schema
                                          ~ref_:
                                            (Author.ref_at Inference_limits.v
                                               "/properties/contextTokens")
                                          () );
                                      ( "maxOutputTokens",
                                        Author.schema
                                          ~ref_:
                                            (Author.ref_at Inference_limits.v
                                               "/properties/maxOutputTokens")
                                          () );
                                      ( "outputTokensPerHour",
                                        Author.schema
                                          ~description:
                                            "How many output tokens the \
                                             provider answers in an hour."
                                          ~type_:[ Integer ] ~minimum:1.
                                          ~maximum:9007199254740991. () );
                                    ]
                                  ~required:
                                    [ "contextTokens"; "maxOutputTokens" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                              ( "scaffoldTokens",
                                Author.schema
                                  ~description:
                                    "The tokens of the prompt around the text."
                                  ~type_:[ Integer ] ~minimum:0.
                                  ~maximum:9007199254740991. () );
                              ( "typesPerCall",
                                Author.schema
                                  ~description:
                                    "How many families of span one call asks \
                                     for."
                                  ~type_:[ Integer ] ~minimum:1.
                                  ~maximum:9007199254740991. () );
                              ( "budget",
                                Author.schema
                                  ~description:"What a unit opens with."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "size",
                                        Author.schema
                                          ~description:
                                            "The size the first piece is cut \
                                             at, in tokens."
                                          ~type_:[ Integer ] ~minimum:0.
                                          ~maximum:9007199254740991. () );
                                      ( "overlap",
                                        Author.schema
                                          ~description:
                                            "What each cut keeps of the piece \
                                             before, in tokens."
                                          ~type_:[ Integer ] ~minimum:0.
                                          ~maximum:9007199254740991. () );
                                      ( "floor",
                                        Author.schema
                                          ~description:
                                            "The least a piece is cut at."
                                          ~type_:[ Integer ] ~minimum:0.
                                          ~maximum:9007199254740991. () );
                                      ( "ceiling",
                                        Author.schema
                                          ~description:
                                            "The most a piece is cut at."
                                          ~type_:[ Integer ] ~minimum:0.
                                          ~maximum:9007199254740991. () );
                                      ( "outputBudget",
                                        Author.schema
                                          ~description:
                                            "The most one call may answer."
                                          ~type_:[ Integer ] ~minimum:0.
                                          ~maximum:9007199254740991. () );
                                    ]
                                  ~required:
                                    [
                                      "size";
                                      "overlap";
                                      "floor";
                                      "ceiling";
                                      "outputBudget";
                                    ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                            ]
                          ~required:
                            [
                              "kind";
                              "why";
                              "limits";
                              "scaffoldTokens";
                              "typesPerCall";
                              "budget";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"Refused"
                          ~description:
                            "A window too small for a unit: the job fails \
                             rather than run."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "kind",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "budget" ]
                                  () );
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "limits",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/limits")
                                  () );
                              ( "scaffoldTokens",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/scaffoldTokens")
                                  () );
                              ( "typesPerCall",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/typesPerCall")
                                  () );
                              ( "refused",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Worker_failure_class_cases.v
                                       "/properties/cases/items/properties/failure/oneOf/0")
                                  () );
                            ]
                          ~required:
                            [
                              "kind";
                              "why";
                              "limits";
                              "scaffoldTokens";
                              "typesPerCall";
                              "refused";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"NextSize"
                          ~description:"The size of the next piece."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "kind",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "step" ] () );
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "size",
                                Author.schema
                                  ~description:
                                    "The size the last piece was cut at."
                                  ~type_:[ Integer ] ~minimum:1.
                                  ~maximum:9007199254740991. () );
                              ( "outcome",
                                Author.schema
                                  ~description:"What the last piece cost."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "recovered",
                                        Author.schema
                                          ~description:
                                            "What the piece's descent \
                                             recovered it at: a size, or \
                                             `uncut`."
                                          ~one_of:
                                            [
                                              Author.schema
                                                ~description:
                                                  "The size the descent \
                                                   recovered the piece at."
                                                ~type_:[ Integer ] ~minimum:1.
                                                ~maximum:9007199254740991. ();
                                              Author.schema
                                                ~description:
                                                  "The descent accepted the \
                                                   piece itself."
                                                ~type_:[ String ]
                                                ~enum:[ String_literal "uncut" ]
                                                ();
                                            ]
                                          () );
                                      ( "outputTokens",
                                        Author.schema
                                          ~description:
                                            "What the provider counted over \
                                             the piece's calls."
                                          ~type_:[ Integer ] ~minimum:0.
                                          ~maximum:9007199254740991. () );
                                    ]
                                  ~required:[]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                              ( "bounds",
                                Author.schema
                                  ~description:
                                    "What the next size is brought inside."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "floor",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/oneOf/0/properties/budget/properties/floor")
                                          () );
                                      ( "ceiling",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/oneOf/0/properties/budget/properties/ceiling")
                                          () );
                                      ( "outputBudget",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/oneOf/0/properties/budget/properties/outputBudget")
                                          () );
                                    ]
                                  ~required:
                                    [ "floor"; "ceiling"; "outputBudget" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                              ( "nextSize",
                                Author.schema
                                  ~description:"The size of the next piece."
                                  ~type_:[ Integer ] ~minimum:0.
                                  ~maximum:9007199254740991. () );
                            ]
                          ~required:
                            [
                              "kind";
                              "why";
                              "size";
                              "outcome";
                              "bounds";
                              "nextSize";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"Pieces"
                          ~description:"The pieces a unit is cut into."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "kind",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "walk" ] () );
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "text",
                                Author.schema ~description:"The text."
                                  ~type_:[ String ] () );
                              ( "budget",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/0/properties/budget")
                                  () );
                              ( "outcomes",
                                Author.schema
                                  ~description:
                                    "What the runner answers for each piece in \
                                     turn."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema
                                       ~description:
                                         "What the runner answers for a piece."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "recovered",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/cases/items/oneOf/2/properties/outcome/properties/recovered")
                                               () );
                                           ( "outputTokens",
                                             Author.schema
                                               ~ref_:
                                                 (Author.local
                                                    "/properties/cases/items/oneOf/2/properties/outcome/properties/outputTokens")
                                               () );
                                           ( "fails",
                                             Author.schema ~type_:[ Boolean ]
                                               ~enum:[ Bool_literal true ] () );
                                         ]
                                       ~required:[]
                                       ~additional_properties:
                                         (Boolean_schema false) ())
                                  () );
                              ( "pieces",
                                Author.schema
                                  ~description:"The pieces the walk hands out."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "at",
                                             Author.schema
                                               ~description:
                                                 "Where the piece was cut, in \
                                                  code points."
                                               ~type_:[ Integer ] ~minimum:0.
                                               ~maximum:9007199254740991. () );
                                           ( "to",
                                             Author.schema
                                               ~description:
                                                 "Where it ran to, in code \
                                                  points."
                                               ~type_:[ Integer ] ~minimum:0.
                                               ~maximum:9007199254740991. () );
                                           ( "size",
                                             Author.schema
                                               ~description:
                                                 "The size it was cut at."
                                               ~type_:[ Integer ] ~minimum:1.
                                               ~maximum:9007199254740991. () );
                                           ( "next",
                                             Author.schema
                                               ~description:
                                                 "Where the next piece is cut, \
                                                  in code points."
                                               ~type_:[ Integer ] ~minimum:0.
                                               ~maximum:9007199254740991. () );
                                         ]
                                       ~required:[ "at"; "to"; "size"; "next" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ())
                                  () );
                              ( "completes",
                                Author.schema
                                  ~description:
                                    "Whether the walk reached the end of the \
                                     text."
                                  ~type_:[ Boolean ] () );
                              ( "resume",
                                Author.schema ~ref_:(Author.ref Unit_cursor.v)
                                  () );
                            ]
                          ~required:
                            [
                              "kind";
                              "why";
                              "text";
                              "budget";
                              "outcomes";
                              "pieces";
                              "completes";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"Result"
                          ~description:"A descent that answers."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "kind",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "descent" ]
                                  () );
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "piece",
                                Author.schema ~description:"The piece."
                                  ~type_:[ String ] ~min_length:1 () );
                              ( "overlap",
                                Author.schema
                                  ~description:
                                    "The overlap the piece was cut with, in \
                                     tokens."
                                  ~type_:[ Integer ] ~minimum:0.
                                  ~maximum:9007199254740991. () );
                              ( "replies",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/5/properties/replies")
                                  () );
                              ( "asked",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/5/properties/asked")
                                  () );
                              ( "result",
                                Author.schema
                                  ~description:"What the descent answers."
                                  ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "items",
                                        Author.schema
                                          ~description:
                                            "The items of every accepted \
                                             piece, in order."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ String ] ())
                                          () );
                                      ( "recovered",
                                        Author.schema
                                          ~ref_:
                                            (Author.local
                                               "/properties/cases/items/oneOf/2/properties/outcome/properties/recovered")
                                          () );
                                      ( "outputTokens",
                                        Author.schema
                                          ~description:
                                            "The sum over the calls that \
                                             answered."
                                          ~type_:[ Integer ] ~minimum:0.
                                          ~maximum:9007199254740991. () );
                                      ( "counted",
                                        Author.schema
                                          ~description:
                                            "The count of each accepted piece \
                                             that had one."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ Integer ]
                                               ~minimum:0.
                                               ~maximum:9007199254740991. ())
                                          () );
                                      ( "underReported",
                                        Author.schema
                                          ~description:
                                            "The verdict of each collapse \
                                             accepted."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema
                                               ~ref_:
                                                 (Author.ref_at
                                                    Worker_failure_class_cases.v
                                                    "/properties/cases/items/properties/failure/oneOf/0/properties/verdict")
                                               ())
                                          () );
                                    ]
                                  ~required:
                                    [ "items"; "counted"; "underReported" ]
                                  ~additional_properties:(Boolean_schema false)
                                  () );
                            ]
                          ~required:
                            [
                              "kind";
                              "why";
                              "piece";
                              "overlap";
                              "replies";
                              "asked";
                              "result";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"Raises"
                          ~description:"A descent that raises."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ( "kind",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "descent" ]
                                  () );
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "piece",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/4/properties/piece")
                                  () );
                              ( "overlap",
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/cases/items/oneOf/4/properties/overlap")
                                  () );
                              ( "replies",
                                Author.schema
                                  ~description:
                                    "What the runner answers to each call in \
                                     turn."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema
                                       ~one_of:
                                         [
                                           Author.schema ~title:"Items"
                                             ~description:"A reply with items."
                                             ~type_:[ Object ]
                                             ~properties:
                                               [
                                                 ( "items",
                                                   Author.schema
                                                     ~description:
                                                       "What the reply found."
                                                     ~type_:[ Array ]
                                                     ~items:
                                                       (Author.schema
                                                          ~type_:[ String ] ())
                                                     () );
                                                 ( "outputTokens",
                                                   Author.schema
                                                     ~description:
                                                       "What the provider \
                                                        counted."
                                                     ~type_:[ Integer ]
                                                     ~minimum:0.
                                                     ~maximum:9007199254740991.
                                                     () );
                                                 ( "counted",
                                                   Author.schema
                                                     ~description:
                                                       "The mentions the call \
                                                        priced."
                                                     ~type_:[ Integer ]
                                                     ~minimum:0.
                                                     ~maximum:9007199254740991.
                                                     () );
                                               ]
                                             ~required:[ "items" ]
                                             ~additional_properties:
                                               (Boolean_schema false) ();
                                           Author.schema ~title:"Fails"
                                             ~description:"A reply that fails."
                                             ~type_:[ Object ]
                                             ~properties:
                                               [
                                                 ( "fails",
                                                   Author.schema
                                                     ~ref_:
                                                       (Author.ref_at
                                                          Worker_failure_class_cases
                                                          .v
                                                          "/properties/cases/items/properties/failure/oneOf/0")
                                                     () );
                                               ]
                                             ~required:[ "fails" ]
                                             ~additional_properties:
                                               (Boolean_schema false) ();
                                         ]
                                       ())
                                  ~min_items:1 () );
                              ( "asked",
                                Author.schema
                                  ~description:
                                    "The calls that must have been made."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema
                                       ~description:
                                         "The span of the piece a call asked \
                                          about."
                                       ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "from",
                                             Author.schema
                                               ~description:
                                                 "Where the span starts, in \
                                                  code points."
                                               ~type_:[ Integer ] ~minimum:0.
                                               ~maximum:9007199254740991. () );
                                           ( "to",
                                             Author.schema
                                               ~description:
                                                 "Where it ends, in code \
                                                  points."
                                               ~type_:[ Integer ] ~minimum:0.
                                               ~maximum:9007199254740991. () );
                                         ]
                                       ~required:[ "from"; "to" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ())
                                  ~min_items:1 () );
                              ( "raises",
                                Author.schema
                                  ~description:
                                    "The index in `replies` of the failure the \
                                     descent ends with."
                                  ~type_:[ Integer ] ~minimum:0.
                                  ~maximum:9007199254740991. () );
                            ]
                          ~required:
                            [
                              "kind";
                              "why";
                              "piece";
                              "overlap";
                              "replies";
                              "asked";
                              "raises";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               () );
         ]
       ~required:[ "sizing"; "cases" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
