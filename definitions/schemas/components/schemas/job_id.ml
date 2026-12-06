open Xynolog_protocol_schema

let v =
  Author.component "JobId"
    (Author.schema
       ~description:
         "A job's id. 1 to 128 of the letters `A`–`Z` and `a`–`z`, the digits, \
          `_` and `-`. It is one segment of a URL and one name in a file \
          system, and it is held to that wherever it enters: a gateway refuses \
          a payload that carries anything else. How one is made is no part of \
          the rule."
       ~type_:[ String ] ~pattern:"^[A-Za-z0-9_-]{1,128}$" ())
