open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "ControlSender"
    (Author.schema ~title:"ControlSender"
       ~description:
         "Which side of the control API sends a message: the client, whose \
          notifications arrive on the launcher's stdin, or the launcher, whose \
          notifications leave on its stdout (LAUNCHER-CONTROL.md F1)."
       ~type_:[ String ]
       ~enum:[ String_literal "client"; String_literal "launcher" ]
       ())
