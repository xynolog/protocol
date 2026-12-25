open Xynolog_protocol_schema

(* A conversation's id, as a pattern writes it inside another. *)
let id = "[a-z0-9_-]{1,128}"

let v =
  Author.component "ConversationId"
    (Author.schema
       ~description:
         "A conversation's id: a name, never a path. 1 to 128 of the letters \
          `a`–`z`, the digits, `_` and `-`. It names the folder the \
          conversation is kept in, and has no capital, since a file system may \
          ignore case: two ids that differed in nothing else would name one \
          folder. Whoever begins a conversation chooses it, and another \
          conversation of the knowledge base has another."
       ~type_:[ String ]
       ~pattern:("^" ^ id ^ "$")
       ())
