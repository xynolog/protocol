open Xynolog_protocol_schema

let v =
  Author.schema_file "discovery" "KbPlacement"
    (Author.schema ~title:"KbPlacement"
       ~description:
         "Where a knowledge base's stack runs: on this machine (local), or in \
          a GitHub codespace whose knowledge base is forwarded here \
          (codespace)."
       ~type_:[ String ]
       ~enum:[ String_literal "local"; String_literal "codespace" ]
       ())
