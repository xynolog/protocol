open Xynolog_protocol_schema

let v =
  Author.schema_file "archivist" "RuleStep"
    (Author.schema ~description:"Changes that are made together, at one place."
       ~type_:[ Object ]
       ~properties:
         [
           ( "within",
             Author.schema
               ~description:
                 "The things they are made to, each list within a thing of the \
                  one before it. Absent where they are made to the state."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Rule_within.v) ())
               ~min_items:1 () );
           ( "set",
             Author.schema ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Rule_change.v) ())
               ~min_items:1 () );
         ]
       ~required:[ "set" ] ~additional_properties:(Boolean_schema false) ())
