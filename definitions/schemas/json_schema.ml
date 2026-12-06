open Xynolog_protocol_schema

let v =
  Author.schema_file "" "JsonSchema"
    (Author.schema
       ~comment:
         "A JSON Schema, written as Protocol writes its own. A table member \
          that holds one names this file, and the compiler reads the member as \
          a schema, resolving the $refs it holds; validating a table admits \
          any value here, and reading it as a schema refuses what is none."
       ())
