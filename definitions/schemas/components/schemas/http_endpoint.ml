open Xynolog_protocol_schema

let v =
  Author.component "HttpEndpoint"
    (Author.schema
       ~description:
         "A knowledge base reached through its gateway, over HTTP. The \
          gateway's origin is the protocol, the host in lowercase and the \
          port; a host that is not a host's name is refused before it is put \
          into a URL (definitions/tables/session/gateway_url_cases.ml)."
       ~type_:[ Object ]
       ~properties:
         [
           ( "kind",
             Author.schema
               ~description:
                 "Discriminant: the endpoint is a gateway reached over HTTP."
               ~type_:[ String ] ~enum:[ String_literal "http" ] () );
           ( "host",
             Author.schema
               ~description:
                 "The gateway's host, as a person or a discovery document gave \
                  it."
               ~type_:[ String ] () );
           ( "port",
             Author.schema ~description:"The gateway's port." ~type_:[ Integer ]
               ~minimum:1. ~maximum:65535. () );
           ( "protocol",
             Author.schema ~description:"What the gateway is reached over."
               ~type_:[ String ]
               ~enum:[ String_literal "http"; String_literal "https" ]
               () );
         ]
       ~required:[ "kind"; "host"; "port"; "protocol" ]
       ())
