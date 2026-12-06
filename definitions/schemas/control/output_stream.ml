open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "OutputStream"
    (Author.schema ~title:"OutputStream"
       ~description:"Which of a container's streams a line was on."
       ~type_:[ String ]
       ~enum:[ String_literal "stdout"; String_literal "stderr" ]
       ())
