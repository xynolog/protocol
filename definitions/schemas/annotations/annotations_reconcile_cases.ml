open Xynolog_protocol_schema

let v =
  Author.table_schema "annotations" "reconcile-cases"
    (Author.schema
       ~description:
         "definitions/tables/annotations/reconcile_cases.ml: where a quoted \
          span is in a text, reconciled, or null where it is refused."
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
                          Author.schema ~description:"The real text."
                            ~type_:[ String ] () );
                        ( "quoted",
                          Author.schema ~ref_:(Author.ref Quoted_text.v) () );
                        ( "reconciled",
                          Author.schema
                            ~any_of:
                              [
                                Author.schema
                                  ~ref_:(Author.ref Reconciled_span.v)
                                  ();
                                Author.schema ~type_:[ Null ] ();
                              ]
                            () );
                      ]
                    ~required:[ "why"; "text"; "quoted"; "reconciled" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
