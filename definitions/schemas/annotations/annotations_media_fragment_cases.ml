open Xynolog_protocol_schema

let why =
  Author.schema
    ~ref_:(Author.ref_at Case_table.v "/properties/cases/items/properties/why")
    ()

let whole description minimum =
  Author.schema ~description ~type_:[ Integer ] ~minimum
    ~maximum:9007199254740991. ()

let region =
  Author.schema
    ~description:
      "The rectangle of the picture the value finds, from the picture's top \
       left; null for the whole of it."
    ~type_:[ Object; Null ]
    ~properties:
      [
        ( "unit",
          Author.schema
            ~description:
              "What its numbers count: the picture's pixels, or hundredths of \
               its width and of its height."
            ~type_:[ String ]
            ~enum:[ String_literal "pixel"; String_literal "percent" ]
            () );
        ("x", whole "Its left edge." 0.);
        ("y", whole "Its top edge." 0.);
        ("width", whole "Its width." 1.);
        ("height", whole "Its height." 1.);
      ]
    ~required:[ "unit"; "x"; "y"; "width"; "height" ]
    ~additional_properties:(Boolean_schema false) ()

let v =
  Author.table_schema "annotations" "media-fragment-cases"
    (Author.schema
       ~description:
         "definitions/tables/annotations/media_fragment_cases.ml: the part of \
          a recording a FragmentSelector's value finds, and the value written \
          of a span of one."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "read",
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
                        ( "found",
                          Author.schema
                            ~description:
                              "The part of the recording the value finds; null \
                               where it finds none."
                            ~type_:[ Object; Null ]
                            ~properties:
                              [
                                ( "start",
                                  Author.schema
                                    ~description:
                                      "The seconds into the recording at which \
                                       the part starts, which is in it."
                                    ~type_:[ Number ] ~minimum:0. () );
                                ( "end",
                                  Author.schema
                                    ~description:
                                      "The seconds into the recording at which \
                                       it ends, which is not in it; null where \
                                       the recording's end is its own."
                                    ~type_:[ Number; Null ] ~minimum:0. () );
                                ("region", region);
                              ]
                            ~required:[ "start"; "end"; "region" ]
                            ~additional_properties:(Boolean_schema false) () );
                      ]
                    ~required:[ "why"; "fragment"; "found" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
           ( "written",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ("why", why);
                        ( "start",
                          Author.schema
                            ~description:"The seconds at which the span starts."
                            ~type_:[ Number ] () );
                        ( "end",
                          Author.schema
                            ~description:"The seconds at which it ends."
                            ~type_:[ Number ] () );
                        ( "fragment",
                          Author.schema
                            ~description:
                              "The value written of the span; null where none \
                               is."
                            ~type_:[ String; Null ] () );
                      ]
                    ~required:[ "why"; "start"; "end"; "fragment" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "read"; "written" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
