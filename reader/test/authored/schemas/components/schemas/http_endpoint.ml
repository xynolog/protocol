open Schema

let v =
  Author.component "HttpEndpoint"
    (Author.schema ~type_:[ Object ]
       ~description:
         "A knowledge base reached through its gateway, over HTTP. The \
          gateway's origin is the protocol, the host in lowercase and the \
          port; a host that is not a host's name is refused before it is put \
          into a URL (specs/src/session/gateway-url-cases.json)."
       ~properties:
         [
           ( "kind",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "http" ]
               ~description:
                 "Discriminant: the endpoint is a gateway reached over HTTP."
               () );
           ( "host",
             Author.schema ~type_:[ String ]
               ~description:
                 "The gateway's host, as a person or a discovery document gave \
                  it."
               () );
           ( "port",
             Author.schema ~type_:[ Integer ] ~minimum:1. ~maximum:65535.
               ~description:"The gateway's port." () );
           ( "protocol",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "http"; String_literal "https" ]
               ~description:"What the gateway is reached over." () );
         ]
       ~required:[ "kind"; "host"; "port"; "protocol" ]
       ())
