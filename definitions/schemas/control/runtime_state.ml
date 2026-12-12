open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "RuntimeState"
    (Author.schema ~title:"RuntimeState"
       ~description:
         "One container runtime the launcher drives: whether this machine has \
          it, and whether it answers."
       ~type_:[ Object ]
       ~properties:
         [
           ("name", Author.schema ~ref_:(Author.ref Runtime.v) ());
           ( "found",
             Author.schema ~description:"Whether it is on the launcher's PATH."
               ~type_:[ Boolean ] () );
           ("verdict", Author.schema ~ref_:(Author.ref Runtime_verdict.v) ());
         ]
       ~required:[ "name"; "found"; "verdict" ]
       ~additional_properties:(Boolean_schema false) ())
