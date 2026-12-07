open Xynolog_protocol_schema

let v =
  Author.table_schema "text" "offset-cases"
    (Author.schema
       ~description:
         "definitions/tables/text/offset_cases.ml: a text, how many code \
          points it is, and the offsets of some spans of it."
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
                        ( "text",
                          Author.schema ~description:"The text."
                            ~type_:[ String ] () );
                        ( "codePoints",
                          Author.schema
                            ~description:"How many code points the text is."
                            ~type_:[ Integer ] ~minimum:0.
                            ~maximum:9007199254740991. () );
                        ( "spans",
                          Author.schema ~description:"Some spans of the text."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ Object ]
                                 ~properties:
                                   [
                                     ( "exact",
                                       Author.schema
                                         ~description:"The span's words."
                                         ~type_:[ String ] ~min_length:1 () );
                                     ( "occurrence",
                                       Author.schema
                                         ~description:
                                           "Which occurrence of the words the \
                                            span is, 1 for the first."
                                         ~type_:[ Integer ] ~minimum:1.
                                         ~maximum:9007199254740991. () );
                                     ( "start",
                                       Author.schema
                                         ~description:
                                           "The code points before the span's \
                                            first."
                                         ~type_:[ Integer ] ~minimum:0.
                                         ~maximum:9007199254740991. () );
                                     ( "end",
                                       Author.schema
                                         ~description:
                                           "The code points before the one \
                                            after the span's last."
                                         ~type_:[ Integer ] ~minimum:0.
                                         ~maximum:9007199254740991. () );
                                   ]
                                 ~required:
                                   [ "exact"; "occurrence"; "start"; "end" ]
                                 ~additional_properties:(Boolean_schema false)
                                 ())
                            ~min_items:1 () );
                      ]
                    ~required:[ "why"; "text"; "codePoints"; "spans" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
