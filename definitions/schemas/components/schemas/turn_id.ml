open Xynolog_protocol_schema

let v =
  Author.component "TurnId"
    (Author.schema
       ~description:
         "A turn's id, which is its own within its conversation. 1 to 128 of \
          the letters `A`–`Z` and `a`–`z`, the digits, `_` and `-`. Whoever \
          adds the turn chooses it, and sends it again with every attempt at \
          that turn."
       ~type_:[ String ]
       ~pattern:("^" ^ Resource_id.id ^ "$")
       ())
