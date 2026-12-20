open Xynolog_protocol_schema

let v =
  Author.schema_file "librarian" "LibrarianStoreAsked"
    (Author.schema
       ~description:
         "How the last thing a Librarian asked of one of its stores ended \
          (LIBRARIAN.md § Health). Reaching a store at its start is such a \
          thing, so none is ever unasked."
       ~type_:[ String ]
       ~enum:[ String_literal "answered"; String_literal "failed" ]
       ())
