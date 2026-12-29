open Xynolog_protocol_schema

let v =
  Author.schema_file "" "LeanAxioms"
    (Author.schema
       ~description:
         "What of Lean's a case that Lean writes is there for: declarations of \
          lean/, by their names. An implementation that fails the case has one \
          of these wrong. Each case of a table that Lean writes states them."
       ~type_:[ Array ]
       ~items:(Author.schema ~type_:[ String ] ~pattern:"\\S" ())
       ~min_items:1 ~unique_items:true ())
