open Xynolog_protocol_schema

let v =
  Author.schema_file "client" "TabVerdict"
    (Author.schema ~title:"TabVerdict"
       ~description:
         "What checking an open resource against its knowledge base concluded."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "gone";
           String_literal "ready";
           String_literal "unknown";
         ]
       ())
