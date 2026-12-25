open Xynolog_protocol_schema

let v =
  Author.component "ToolCallOutcome"
    (Author.schema
       ~description:
         "What became of a tool call: the tool `returned`, it `failed`, or the \
          person `declined` the call, so that it was never made."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "returned";
           String_literal "failed";
           String_literal "declined";
         ]
       ())
