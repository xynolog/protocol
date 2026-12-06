open Xynolog_protocol_schema

let v =
  Author.component "LogLevel"
    (Author.schema
       ~description:
         "How much a service logs: the least severe level it writes, from \
          error, the most severe, to debug."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "error";
           String_literal "warn";
           String_literal "info";
           String_literal "http";
           String_literal "debug";
         ]
       ())
