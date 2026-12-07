open Xynolog_protocol_schema

let v =
  Author.table_schema "librarian" "window-cases"
    (Author.schema
       ~description:
         "definitions/tables/librarian/window_cases.ml: a text, what an \
          annotation's target selects of it, a window, and the text before the \
          selection, the selection and the text after it."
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
                        Author.schema ~title:"Around" ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "around",
                                Author.schema
                                  ~description:
                                    "The cut the Librarian makes where it \
                                     summarizes an annotation."
                                  ~one_of:
                                    [
                                      Author.schema ~title:"Context"
                                        ~description:"A cut that answers."
                                        ~type_:[ Object ]
                                        ~properties:
                                          [
                                            ( "text",
                                              Author.schema
                                                ~description:"The text."
                                                ~type_:[ String ] () );
                                            ( "selector",
                                              Author.schema
                                                ~ref_:
                                                  (Author.ref
                                                     Annotation_selector.v)
                                                () );
                                            ( "window",
                                              Author.schema
                                                ~description:
                                                  "How much text to take on \
                                                   each side, each its own \
                                                   count."
                                                ~type_:[ Object ]
                                                ~properties:
                                                  [
                                                    ( "before",
                                                      Author.schema
                                                        ~description:
                                                          "How much text to \
                                                           take before the \
                                                           selection, in code \
                                                           points."
                                                        ~type_:[ Integer ]
                                                        ~minimum:0.
                                                        ~maximum:
                                                          9007199254740991.
                                                        () );
                                                    ( "after",
                                                      Author.schema
                                                        ~description:
                                                          "How much text to \
                                                           take after the \
                                                           selection, in code \
                                                           points."
                                                        ~type_:[ Integer ]
                                                        ~minimum:0.
                                                        ~maximum:
                                                          9007199254740991.
                                                        () );
                                                  ]
                                                ~required:[ "before"; "after" ]
                                                ~additional_properties:
                                                  (Boolean_schema false) () );
                                            ( "context",
                                              Author.schema
                                                ~description:
                                                  "The text around the \
                                                   selection."
                                                ~type_:[ Object ]
                                                ~properties:
                                                  [
                                                    ( "before",
                                                      Author.schema
                                                        ~description:
                                                          "The text from the \
                                                           selection's start \
                                                           less the window, or \
                                                           from the text's \
                                                           start where that is \
                                                           nearer, up to the \
                                                           selection's start."
                                                        ~type_:[ String ] () );
                                                    ( "selected",
                                                      Author.schema
                                                        ~description:
                                                          "The text from the \
                                                           selection's start \
                                                           to its end."
                                                        ~type_:[ String ] () );
                                                    ( "after",
                                                      Author.schema
                                                        ~description:
                                                          "The text from the \
                                                           selection's end to \
                                                           its end and the \
                                                           window, or to the \
                                                           text's end where \
                                                           that is nearer."
                                                        ~type_:[ String ] () );
                                                  ]
                                                ~required:
                                                  [
                                                    "before";
                                                    "selected";
                                                    "after";
                                                  ]
                                                ~additional_properties:
                                                  (Boolean_schema false) () );
                                          ]
                                        ~required:
                                          [ "text"; "window"; "context" ]
                                        ~additional_properties:
                                          (Boolean_schema false) ();
                                      Author.schema ~title:"Refused"
                                        ~description:"A cut that is refused."
                                        ~type_:[ Object ]
                                        ~properties:
                                          [
                                            ( "text",
                                              Author.schema
                                                ~description:"The text."
                                                ~type_:[ String ] () );
                                            ( "selector",
                                              Author.schema
                                                ~ref_:
                                                  (Author.ref
                                                     Annotation_selector.v)
                                                () );
                                            ( "window",
                                              Author.schema
                                                ~ref_:
                                                  (Author.local
                                                     "/properties/cases/items/oneOf/0/properties/around/oneOf/0/properties/window")
                                                () );
                                            ( "refused",
                                              Author.schema
                                                ~description:
                                                  "The cut fails: nothing \
                                                   places a selection."
                                                ~type_:[ Boolean ]
                                                ~enum:[ Bool_literal true ] ()
                                            );
                                          ]
                                        ~required:
                                          [ "text"; "window"; "refused" ]
                                        ~additional_properties:
                                          (Boolean_schema false) ();
                                    ]
                                  () );
                            ]
                          ~required:[ "why"; "around" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"Gathered" ~type_:[ Object ]
                          ~properties:
                            [
                              ( "why",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Case_table.v
                                       "/properties/cases/items/properties/why")
                                  () );
                              ( "gathered",
                                Author.schema
                                  ~description:"The cut in a gathered context."
                                  ~one_of:
                                    [
                                      Author.schema ~title:"Context"
                                        ~description:
                                          "A cut that answers: the text around \
                                           the selection, or null where \
                                           nothing places one."
                                        ~type_:[ Object ]
                                        ~properties:
                                          [
                                            ( "text",
                                              Author.schema
                                                ~description:"The text."
                                                ~type_:[ String ] () );
                                            ( "selector",
                                              Author.schema
                                                ~ref_:
                                                  (Author.ref
                                                     Annotation_selector.v)
                                                () );
                                            ( "window",
                                              Author.schema
                                                ~description:
                                                  "How much text to take on \
                                                   each side of the selection, \
                                                   one count, in code points."
                                                ~type_:[ Integer ] ~minimum:0.
                                                ~maximum:9007199254740991. () );
                                            ( "context",
                                              Author.schema
                                                ~any_of:
                                                  [
                                                    Author.schema
                                                      ~ref_:
                                                        (Author.local
                                                           "/properties/cases/items/oneOf/0/properties/around/oneOf/0/properties/context")
                                                      ();
                                                    Author.schema
                                                      ~type_:[ Null ] ();
                                                  ]
                                                () );
                                          ]
                                        ~required:
                                          [ "text"; "window"; "context" ]
                                        ~additional_properties:
                                          (Boolean_schema false) ();
                                      Author.schema ~title:"Refused"
                                        ~description:"A cut that is refused."
                                        ~type_:[ Object ]
                                        ~properties:
                                          [
                                            ( "text",
                                              Author.schema
                                                ~description:"The text."
                                                ~type_:[ String ] () );
                                            ( "selector",
                                              Author.schema
                                                ~ref_:
                                                  (Author.ref
                                                     Annotation_selector.v)
                                                () );
                                            ( "window",
                                              Author.schema
                                                ~ref_:
                                                  (Author.local
                                                     "/properties/cases/items/oneOf/1/properties/gathered/oneOf/0/properties/window")
                                                () );
                                            ( "refused",
                                              Author.schema
                                                ~description:
                                                  "The window is less than 100 \
                                                   or more than 5000, and \
                                                   nothing is cut."
                                                ~type_:[ Boolean ]
                                                ~enum:[ Bool_literal true ] ()
                                            );
                                          ]
                                        ~required:
                                          [ "text"; "window"; "refused" ]
                                        ~additional_properties:
                                          (Boolean_schema false) ();
                                    ]
                                  () );
                            ]
                          ~required:[ "why"; "gathered" ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
