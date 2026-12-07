open Xynolog_protocol_schema

let why =
  Author.schema
    ~ref_:(Author.ref_at Case_table.v "/properties/cases/items/properties/why")
    ()

let coordinate description = Author.schema ~description ~type_:[ Number ] ()

let v =
  Author.table_schema "annotations" "region-cases"
    (Author.schema
       ~description:
         "definitions/tables/annotations/region_cases.ml: the region an \
          SvgSelector's markup draws on an image, the markup written of one, \
          and the region a PDF's FragmentSelector value finds on a page."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "shapes",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ("why", why);
                        ( "svg",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Svg_selector.v "/properties/value")
                            () );
                        ( "shape",
                          Author.schema
                            ~description:
                              "The region the markup draws; null where it \
                               draws none."
                            ~any_of:
                              [
                                Author.schema
                                  ~ref_:
                                    (Author.local
                                       "/properties/written/items/properties/shape")
                                  ();
                                Author.schema ~type_:[ Null ] ();
                              ]
                            () );
                      ]
                    ~required:[ "why"; "svg"; "shape" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "written",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ("why", why);
                        ( "shape",
                          Author.schema
                            ~description:
                              "A region of an image, in the image's own pixels \
                               from its top left."
                            ~one_of:
                              [
                                Author.schema ~title:"Rect" ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ("x", coordinate "Its left edge.");
                                      ("y", coordinate "Its top edge.");
                                      ("width", coordinate "Its width.");
                                      ("height", coordinate "Its height.");
                                    ]
                                  ~required:[ "x"; "y"; "width"; "height" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                                Author.schema ~title:"Circle" ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ("cx", coordinate "Its centre's x.");
                                      ("cy", coordinate "Its centre's y.");
                                      ("r", coordinate "Its radius.");
                                    ]
                                  ~required:[ "cx"; "cy"; "r" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                                Author.schema ~title:"Polygon" ~type_:[ Object ]
                                  ~properties:
                                    [
                                      ( "points",
                                        Author.schema
                                          ~description:
                                            "Its corners, in the order the \
                                             markup has them."
                                          ~type_:[ Array ]
                                          ~items:
                                            (Author.schema ~type_:[ Object ]
                                               ~properties:
                                                 [
                                                   ("x", coordinate "Its x.");
                                                   ("y", coordinate "Its y.");
                                                 ]
                                               ~required:[ "x"; "y" ]
                                               ~additional_properties:
                                                 (Boolean_schema false) ())
                                          ~min_items:3 () );
                                    ]
                                  ~required:[ "points" ]
                                  ~additional_properties:(Boolean_schema false)
                                  ();
                              ]
                            () );
                        ( "svg",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Svg_selector.v "/properties/value")
                            () );
                      ]
                    ~required:[ "why"; "shape"; "svg" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "fragments",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ("why", why);
                        ( "fragment",
                          Author.schema
                            ~ref_:
                              (Author.ref_at Fragment_selector.v
                                 "/properties/value")
                            () );
                        ( "region",
                          Author.schema
                            ~description:
                              "The page and the rectangle on it the value \
                               finds; null where it finds none."
                            ~any_of:
                              [
                                Author.schema
                                  ~ref_:(Author.ref Pdf_coordinate.v)
                                  ();
                                Author.schema ~type_:[ Null ] ();
                              ]
                            () );
                      ]
                    ~required:[ "why"; "fragment"; "region" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "shapes"; "written"; "fragments" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
