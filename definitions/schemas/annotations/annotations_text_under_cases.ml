open Xynolog_protocol_schema

let why =
  Author.schema
    ~ref_:(Author.ref_at Case_table.v "/properties/cases/items/properties/why")
    ()

let anchored = Author.schema ~ref_:(Author.ref Anchored_text.v) ()
let rect = Author.schema ~ref_:(Author.ref Pdf_coordinate.v) ()

let v =
  Author.table_schema "annotations" "text-under-cases"
    (Author.schema
       ~description:
         "definitions/tables/annotations/text_under_cases.ml: the text a \
          rectangle on a page has under it, or why the anchored text is \
          refused."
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
                        Author.schema ~title:"Answered"
                          ~description:"A rectangle, and the text under it."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ("why", why);
                              ("anchored", anchored);
                              ("rect", rect);
                              ( "under",
                                Author.schema
                                  ~description:
                                    "The text under the rectangle; empty where \
                                     it has none."
                                  ~type_:[ String ] () );
                            ]
                          ~required:[ "why"; "anchored"; "rect"; "under" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"Refused"
                          ~description:
                            "An anchored text refused, whatever the rectangle: \
                             the refusal is a span-refusal code of \
                             definitions/tables/errors/codes.ml."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ("why", why);
                              ("anchored", anchored);
                              ("rect", rect);
                              ( "refused",
                                Author.schema
                                  ~ref_:
                                    (Author.ref_at Errors_codes.v
                                       "/properties/job/properties/codes/items/properties/code")
                                  () );
                            ]
                          ~required:[ "why"; "anchored"; "rect"; "refused" ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               ~min_items:1 () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
