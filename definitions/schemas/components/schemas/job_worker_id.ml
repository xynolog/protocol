open Xynolog_protocol_schema

let v =
  Author.component "JobWorkerId"
    (Author.schema
       ~description:
         "The id of one worker of an account, which its program makes when it \
          starts, anew each time. A worker is its account and its id together."
       ~type_:[ String ] ~pattern:"^[A-Za-z0-9_-]{1,64}$" ())
