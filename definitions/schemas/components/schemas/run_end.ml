open Xynolog_protocol_schema

let v =
  Author.component "RunEnd"
    (Author.schema
       ~description:
         "How a run ended without an answer: it `failed`, or somebody \
          `stopped` it. A run that answers is ended by its turn."
       ~type_:[ String ]
       ~enum:[ String_literal "failed"; String_literal "stopped" ]
       ())
