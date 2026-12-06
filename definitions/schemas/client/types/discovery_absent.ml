open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "DiscoveryAbsent"
    (Author.schema ~title:"DiscoveryAbsent"
       ~description:"No launcher was found, and why." ~type_:[ Object ]
       ~properties:
         [
           ( "kind",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "absent" ]
               () );
           ( "reason",
             Author.schema
               ~ref_:(Author.ref Discovery_absent_reason.v)
               ~description:"Why." () );
           ( "diagnostic",
             Author.schema
               ~description:
                 "What was wrong, in words, when there is more to say."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:[ "kind"; "reason" ]
       ~additional_properties:(Boolean_schema false) ())
