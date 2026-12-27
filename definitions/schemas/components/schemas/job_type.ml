open Xynolog_protocol_schema

let v =
  Author.component "JobType"
    (Author.schema
       ~description:
         "What a job does, as the verb that asks for it: `mark` annotates a \
          resource, `yield` makes one, or makes the anchored text of one. A \
          job description is its `jobType` and the parameters that verb takes; \
          a `mark` job's parameters state its motivation, and a `yield` job's \
          what it yields."
       ~type_:[ String ]
       ~enum:[ String_literal "mark"; String_literal "yield" ]
       ())
