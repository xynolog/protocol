open Xynolog_protocol_schema

let v =
  Author.component "RunId"
    (Author.schema
       ~description:
         "The id of a run of a model, which is its own within its \
          conversation. 1 to 128 of the letters `A`–`Z` and `a`–`z`, the \
          digits, `_` and `-`. Whoever starts the run chooses it."
       ~type_:[ String ]
       ~pattern:("^" ^ Resource_id.id ^ "$")
       ())
