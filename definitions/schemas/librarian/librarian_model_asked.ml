open Xynolog_protocol_schema

let v =
  Author.schema_file "librarian" "LibrarianModelAsked"
    (Author.schema
       ~description:
         "How the last thing a Librarian asked of one of its models ended \
          (LIBRARIAN.md § Health): `unasked` of one it has asked nothing since \
          it started."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "unasked";
           String_literal "answered";
           String_literal "failed";
         ]
       ())
