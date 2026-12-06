open Xynolog_protocol_schema

let v =
  Author.schema_file "sign-in-store" "System"
    (Author.schema ~title:"System"
       ~description:
         "What a state home differs by \
          (definitions/schemas/sign_in_store/README.md): macOS, Windows, and \
          every other system."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "macos";
           String_literal "windows";
           String_literal "other";
         ]
       ())
