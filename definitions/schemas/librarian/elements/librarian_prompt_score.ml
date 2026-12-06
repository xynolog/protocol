open Xynolog_protocol_schema

let v =
  Author.schema_file "librarian/elements" "LibrarianPromptScore"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ("candidate", Author.schema ~type_:[ Number ] ());
           ("score", Author.schema ~type_:[ Number ] ());
         ]
       ~required:[ "candidate"; "score" ]
       ~additional_properties:(Boolean_schema false) ())
