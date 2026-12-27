open Xynolog_protocol_schema

let v =
  Author.component "JobError"
    (Author.schema
       ~description:
         "What went wrong with a job, in words, for whoever asked for it. A \
          client that has more to say cuts it to this."
       ~type_:[ String ] ~min_length:1 ~max_length:2000 ())
