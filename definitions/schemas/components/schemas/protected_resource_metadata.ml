open Xynolog_protocol_schema

let v =
  Author.component "ProtectedResourceMetadata"
    (Author.schema
       ~description:
         "OAuth 2.0 Protected Resource Metadata (RFC 9728): which \
          authorization server this knowledge base trusts, served at \
          /.well-known/oauth-protected-resource so a client — a desktop app, \
          an MCP client — learns where to send a user to sign in without \
          configuration. A 401 from any protected route points here in its \
          WWW-Authenticate challenge."
       ~type_:[ Object ]
       ~properties:
         [
           ( "resource",
             Author.schema
               ~description:
                 "This knowledge base's resource identifier: its did:web \
                  identity resolved to an https URL \
                  (did:web:example.github.io:my-kb identifies \
                  https://example.github.io/my-kb). This is the exact value a \
                  token's aud claim must carry. It is an identifier, not an \
                  address — nothing dereferences it, and a knowledge base \
                  reached over http in local development still names itself by \
                  the https form, which is what makes the value stable across \
                  every host, port and proxy it is reached through."
               ~type_:[ String ] () );
           ( "authorization_servers",
             Author.schema
               ~description:
                 "Issuer identifiers whose tokens this resource accepts — the \
                  configured identity issuer."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
           ( "bearer_methods_supported",
             Author.schema
               ~description:
                 "How a bearer token reaches this resource: the Authorization \
                  header only."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ String ]
                    ~enum:[ String_literal "header" ]
                    ())
               () );
           ( "resource_name",
             Author.schema
               ~description:
                 "The knowledge base's name, for a client's sign-in prompt."
               ~type_:[ String ] () );
         ]
       ~required:
         [ "resource"; "authorization_servers"; "bearer_methods_supported" ]
       ~additional_properties:(Boolean_schema false) ())
