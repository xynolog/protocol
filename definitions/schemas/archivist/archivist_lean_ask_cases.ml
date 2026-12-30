open Xynolog_protocol_schema

let as_ table member =
  Author.schema
    ~ref_:(Author.ref_at table ("/properties/cases/items/properties/" ^ member))
    ()

let v =
  Author.table_schema "archivist" "lean-ask-cases"
    (Author.schema
       ~description:
         "definitions/tables/archivist/lean_ask_cases.ml: more of what \
          definitions/tables/archivist/ask_cases.ml has, of the same \
          resources, which Lean writes."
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
                        ("why", as_ Case_table.v "why");
                        ( "axioms",
                          Author.schema ~ref_:(Author.ref Lean_axioms.v) () );
                        ("events", as_ Archivist_ask_cases.v "events");
                        ("asked", as_ Archivist_ask_cases.v "asked");
                        ("comesTo", as_ Archivist_ask_cases.v "comesTo");
                      ]
                    ~required:[ "why"; "axioms"; "events"; "asked"; "comesTo" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
