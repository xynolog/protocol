open Xynolog_protocol_schema

let v =
  Author.schema_file "archivist" "RuleMember"
    (Author.schema ~description:"A member of a thing, and what it is."
       ~type_:[ Object ]
       ~properties:
         [
           ( "member",
             Rule_term.name "The member, each within the one before it." );
           ("value", Author.schema ~ref_:(Author.ref Rule_term.v) ());
         ]
       ~required:[ "member"; "value" ]
       ~additional_properties:(Boolean_schema false) ())
