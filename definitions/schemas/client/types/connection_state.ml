open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "ConnectionState"
    (Author.schema ~title:"ConnectionState"
       ~description:
         "Where a client's stream is: one of the states of \
          definitions/tables/client/connection_states.ml, which says what each \
          means and where it moves."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "initial";
           String_literal "connecting";
           String_literal "open";
           String_literal "reconnecting";
           String_literal "degraded";
           String_literal "unauthenticated";
           String_literal "closed";
         ]
       ())
