open Xynolog_protocol_schema

let why =
  Author.schema
    ~ref_:(Author.ref_at Case_table.v "/properties/cases/items/properties/why")
    ()

let selector = Author.schema ~ref_:(Author.ref Fragment_selector.v) ()
let rectangle = Author.schema ~ref_:(Author.ref Pdf_coordinate.v) ()

let v =
  Author.table_schema "annotations" "pdf-fragment-cases"
    (Author.schema
       ~description:
         "definitions/tables/annotations/pdf_fragment_cases.ml: the rectangle \
          on a page of a PDF that a FragmentSelector finds, and the \
          FragmentSelector written of one."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "functions",
             Author.schema
               ~description:
                 "What finds a rectangle and what writes a selector, each by \
                  the name every SDK spells in its own convention."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ String ] ~pattern:"^[a-z][A-Za-z]*$" ())
               ~min_items:1 ~unique_items:true () );
           ( "read",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ("why", why);
                        ("selector", selector);
                        ( "rectangle",
                          Author.schema
                            ~description:
                              "The rectangle the selector finds; null where it \
                               finds none."
                            ~any_of:
                              [ rectangle; Author.schema ~type_:[ Null ] () ]
                            () );
                      ]
                    ~required:[ "why"; "selector"; "rectangle" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "written",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~one_of:
                      [
                        Author.schema ~title:"Written"
                          ~description:
                            "A rectangle, and the selector written of it."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ("why", why);
                              ("rectangle", rectangle);
                              ("selector", selector);
                            ]
                          ~required:[ "why"; "rectangle"; "selector" ]
                          ~additional_properties:(Boolean_schema false) ();
                        Author.schema ~title:"Refused"
                          ~description:
                            "A rectangle no selector is written of: the call \
                             that would write one fails."
                          ~type_:[ Object ]
                          ~properties:
                            [
                              ("why", why);
                              ( "rectangle",
                                Author.schema
                                  ~comment:
                                    "The members of a PdfCoordinate, as JSON, \
                                     that are none: an SDK's own type may hold \
                                     them where PdfCoordinate does not."
                                  () );
                              ( "refused",
                                Author.schema ~type_:[ Boolean ]
                                  ~enum:[ Bool_literal true ] () );
                            ]
                          ~required:[ "why"; "rectangle"; "refused" ]
                          ~additional_properties:(Boolean_schema false) ();
                      ]
                    ())
               ~min_items:1 () );
         ]
       ~required:[ "functions"; "read"; "written" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
