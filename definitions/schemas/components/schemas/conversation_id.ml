open Xynolog_protocol_schema

(* A conversation's id, as a pattern writes it inside another. *)
let id = Resource_id.id

let v =
  Author.component "ConversationId"
    (Author.schema
       ~description:
         "A conversation's id: a name, never a path. 1 to 128 of the letters \
          `A`–`Z` and `a`–`z`, the digits, `_` and `-`. It is one name in a \
          file system, the folder the conversation is kept in. Whoever begins \
          a conversation chooses it, and another conversation of the knowledge \
          base has another."
       ~type_:[ String ]
       ~pattern:("^" ^ id ^ "$")
       ())
