open Xynolog_protocol_schema

let v =
  Author.component "KbDid"
    (Author.schema
       ~description:
         "A knowledge base's DID: `did:web:` and its domain, with no \
          whitespace in it. What a knowledge base reports of itself: the \
          knowledge base a service's health names, and the one a client \
          connected to."
       ~type_:[ String ] ~pattern:"^did:web:\\S+$" ())
