open Xynolog_protocol_schema

let v =
  Author.schema_file "stack" "StackApiVersion"
    (Author.schema ~title:"StackApiVersion"
       ~description:
         "The group and version of Xynolog's kinds. The group names who \
          defines a kind, under the domain the knowledge bases' DIDs use; \
          which knowledge base a document is about is said inside it."
       ~type_:[ String ] ~const:(String_literal "xynolog.org/v1alpha1") ())
