open Xynolog_protocol_schema

let v =
  Author.schema_file "" "KbDid"
    (Author.schema
       ~description:
         "A knowledge base's DID: `did:web:` and its domain. No API states one \
          as such, so it is no component."
       ~type_:[ String ] ~pattern:"^did:web:\\S+$" ())
