open Xynolog_protocol_schema

let v =
  Author.schema_file "librarian/elements" "LibrarianPromptSuggestion"
    (Author.schema ~type_:[ Object ]
       ~properties:[ ("suggestion", Author.schema ~type_:[ String ] ()) ]
       ~required:[ "suggestion" ] ~additional_properties:(Boolean_schema false)
       ())
