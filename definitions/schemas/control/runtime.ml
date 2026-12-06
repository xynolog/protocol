open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "Runtime"
    (Author.schema ~title:"Runtime"
       ~description:
         "A container runtime the launcher drives, as --runtime names it: \
          Apple container, Docker or Podman."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "container";
           String_literal "docker";
           String_literal "podman";
         ]
       ())
