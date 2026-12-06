open Xynolog_protocol_schema

let v =
  Author.component "LocalEndpoint"
    (Author.schema
       ~description:
         "A knowledge base the host process has loaded and reaches through a \
          transport with no wire."
       ~type_:[ Object ]
       ~properties:
         [
           ( "kind",
             Author.schema
               ~description:"Discriminant: the endpoint is in the host process."
               ~type_:[ String ] ~enum:[ String_literal "local" ] () );
           ( "kbId",
             Author.schema
               ~description:
                 "Which loaded knowledge base, named by an id that means \
                  something to the host process alone."
               ~type_:[ String ] () );
         ]
       ~required:[ "kind"; "kbId" ] ())
