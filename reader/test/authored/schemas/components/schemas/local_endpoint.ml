open Schema

let v =
  Author.component "LocalEndpoint"
    (Author.schema ~type_:[ Object ]
       ~description:
         "A knowledge base the host process has loaded and reaches through a \
          transport with no wire."
       ~properties:
         [
           ( "kind",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "local" ]
               ~description:"Discriminant: the endpoint is in the host process."
               () );
           ( "kbId",
             Author.schema ~type_:[ String ]
               ~description:
                 "Which loaded knowledge base, named by an id that means \
                  something to the host process alone."
               () );
         ]
       ~required:[ "kind"; "kbId" ] ())
