open Xynolog_protocol_schema

let v =
  Author.component "CallId"
    (Author.schema
       ~description:
         "The id of a tool call, which is its own within its run. 1 to 128 of \
          the letters `A`–`Z` and `a`–`z`, the digits, `_` and `-`. Whoever \
          records the call chooses it. A model's own id for a call may be one, \
          where it is of this form."
       ~type_:[ String ]
       ~pattern:("^" ^ Resource_id.id ^ "$")
       ())
