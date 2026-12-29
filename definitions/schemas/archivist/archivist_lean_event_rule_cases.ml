open Xynolog_protocol_schema

let as_ table member =
  Author.schema
    ~ref_:(Author.ref_at table ("/properties/cases/items/properties/" ^ member))
    ()

let v =
  Author.table_schema "archivist" "lean-event-rule-cases"
    (Author.schema
       ~description:
         "definitions/tables/archivist/lean_event_rule_cases.ml: more of what \
          definitions/tables/archivist/event_rule_cases.ml has, which Lean \
          writes."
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
                        ("events", as_ Archivist_event_rule_cases.v "events");
                        ("comesTo", as_ Archivist_event_rule_cases.v "comesTo");
                      ]
                    ~required:[ "why"; "axioms"; "events"; "comesTo" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
