open Xynolog_protocol_schema

(* What a text given to a model was made as. *)
let given = [ "instructions"; "tool-definitions" ]

let v =
  Author.component "MadeAs"
    (Author.schema
       ~description:
         "What a resource was made as, when it was made for a conversation: a \
          `message` of one, or a text a model was given, its `instructions` or \
          its `tool-definitions`. It is the Archivist's word, written when the \
          resource is made, and names no conversation: which one points to the \
          resource is in the conversation's own log."
       ~type_:[ String ]
       ~enum:
         (List.map
            (fun word -> Schema.String_literal word)
            ("message" :: given))
       ())
