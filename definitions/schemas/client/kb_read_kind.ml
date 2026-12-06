open Xynolog_protocol_schema

let v =
  Author.schema_file "client" "KbReadKind"
    (Author.schema ~title:"KbReadKind"
       ~description:
         "What reading the active knowledge base against its entry concluded."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "recorded";
           String_literal "conflict";
           String_literal "no-verdict";
         ]
       ())
