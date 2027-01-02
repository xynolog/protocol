open Xynolog_protocol_schema

let as_ table member =
  Author.schema
    ~ref_:(Author.ref_at table ("/properties/cases/items/properties/" ^ member))
    ()

let v =
  Author.table_schema "control" "lean-sequence-cases"
    (Author.schema
       ~description:
         "definitions/tables/control/lean_sequence_cases.ml: more of what \
          definitions/tables/control/sequence_cases.ml has, which Lean writes."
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
                        ("steps", as_ Control_sequence_cases.v "steps");
                      ]
                    ~required:[ "why"; "axioms"; "steps" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
