open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "RuntimeVerdict"
    (Author.schema ~title:"RuntimeVerdict"
       ~description:
         "Whether a container runtime answers the launcher's check of it: \
          answers: the check succeeded. refuses: the check ran and failed: the \
          runtime's service or daemon is not running. no-verdict: the check \
          did not end within its bound, or could not be run, as for a runtime \
          this machine does not have."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "answers";
           String_literal "refuses";
           String_literal "no-verdict";
         ]
       ())
