open Xynolog_protocol_schema

let attribute name =
  Author.schema
    ~description:
      (Printf.sprintf "The root element's `%s`; null where it has none." name)
    ~type_:[ String; Null ] ()

let side description =
  Author.schema ~description ~type_:[ Number ] ~minimum:0. ()

let v =
  Author.table_schema "annotations" "svg-size-cases"
    (Author.schema
       ~description:
         "definitions/tables/annotations/svg_size_cases.ml: the size of an \
          SVG, in whose pixels a region of it is counted, by what its root \
          element states."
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
                        ("width", attribute "width");
                        ("height", attribute "height");
                        ("viewBox", attribute "viewBox");
                        ( "size",
                          Author.schema
                            ~description:"The SVG's size, in CSS pixels."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ("width", side "How wide it is.");
                                ("height", side "How high it is.");
                              ]
                            ~required:[ "width"; "height" ]
                            ~additional_properties:(Boolean_schema false) () );
                      ]
                    ~required:[ "why"; "width"; "height"; "viewBox"; "size" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
