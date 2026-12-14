open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "Runtime"
    (Author.schema ~title:"Runtime"
       ~description:
         "A container runtime the launcher drives, as --runtime names it: \
          Apple container, Podman or Docker, listed in the order the launcher \
          prefers them when nothing chooses one, which is the order \
          runtimes.status answers them in."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "container";
           String_literal "podman";
           String_literal "docker";
         ]
       ())
