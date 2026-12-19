open Xynolog_protocol_schema

let v =
  Author.table_schema "librarian" "reply-cases"
    (Author.schema
       ~description:
         "definitions/tables/librarian/reply_cases.ml: what the Librarian \
          reads from a model's reply to a prompt asked for elements."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~one_of:
                      [
                        Author.schema ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "reader",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "scores" ]
                                  () );
                              ( "elements",
                                Author.schema
                                  ~description:"The array the model answered."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema
                                       ~comment:
                                         "An element the model answered: any \
                                          JSON value, since an element that is \
                                          not what was asked for is read too."
                                       ())
                                  () );
                              ( "candidates",
                                Author.schema
                                  ~description:
                                    "How many candidates the score prompt \
                                     listed, numbered from 1."
                                  ~type_:[ Integer ] ~minimum:1.
                                  ~maximum:9007199254740991. () );
                              ( "scores",
                                Author.schema
                                  ~description:
                                    "The scores read, one for each candidate \
                                     given one."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema ~type_:[ Object ]
                                       ~properties:
                                         [
                                           ( "candidate",
                                             Author.schema
                                               ~description:
                                                 "The candidate's number."
                                               ~type_:[ Integer ] ~minimum:1.
                                               ~maximum:9007199254740991. () );
                                           ( "score",
                                             Author.schema
                                               ~description:
                                                 "The score read for it."
                                               ~type_:[ Number ] ~minimum:0.
                                               ~maximum:1. () );
                                         ]
                                       ~required:[ "candidate"; "score" ]
                                       ~additional_properties:
                                         (Boolean_schema false) ())
                                  () );
                            ]
                          ~required:
                            [
                              "why";
                              "reader";
                              "elements";
                              "candidates";
                              "scores";
                            ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "reader",
                                Author.schema ~type_:[ String ]
                                  ~enum:[ String_literal "suggestions" ]
                                  () );
                              ( "elements",
                                Author.schema
                                  ~description:"The array the model answered."
                                  ~type_:[ Array ]
                                  ~items:
                                    (Author.schema
                                       ~comment:
                                         "An element the model answered: any \
                                          JSON value, since an element that is \
                                          not what was asked for is read too."
                                       ())
                                  () );
                              ( "suggestions",
                                Author.schema
                                  ~description:
                                    "The suggestions read, or null where none \
                                     is read."
                                  ~type_:[ Array; Null ]
                                  ~items:
                                    (Author.schema
                                       ~description:
                                         "A suggestion, without the white \
                                          space at its two ends."
                                       ~type_:[ String ] ~min_length:1 ())
                                  ~min_items:1
                                  ~max_items:Gathered_context.most_suggestions
                                  () );
                            ]
                          ~required:
                            [ "why"; "reader"; "elements"; "suggestions" ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
