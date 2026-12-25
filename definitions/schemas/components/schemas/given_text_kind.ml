open Xynolog_protocol_schema

let words = [ "instructions"; "tool-definitions" ]

let v =
  Author.component "GivenTextKind"
    (Author.schema
       ~description:
         "Which text a model is given beside a conversation: its \
          `instructions`, or its `tool-definitions`. Each is what the text's \
          resource was made as."
       ~type_:[ String ]
       ~enum:(List.map (fun word -> Schema.String_literal word) words)
       ())
