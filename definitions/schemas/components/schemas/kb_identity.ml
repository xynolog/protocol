open Xynolog_protocol_schema

let v =
  Author.component "KbIdentity"
    (Author.schema
       ~description:
         "A knowledge base's committed identity (`project.name` and \
          `site.domain` in its .xynolog/config.yaml), as a service's document \
          names the knowledge base it serves. Its telemetry names it by its \
          DID (`xynolog.kb`, \
          definitions/tables/service_telemetry/telemetry.ml)."
       ~type_:[ Object ]
       ~properties:
         [
           ( "name",
             Author.schema
               ~description:
                 "Its name. The gateway publishes it as its resource \
                  metadata's `resource_name`."
               ~type_:[ String ] ~min_length:1 () );
           ( "domain",
             Author.schema
               ~description:
                 "Its did:web domain: its permanent identity, the source of \
                  the audience its tokens must carry, and the authority its \
                  people and agents are named under."
               ~type_:[ String ] ~min_length:1 ~pattern:"^\\S+$" () );
         ]
       ~required:[ "name"; "domain" ]
       ~additional_properties:(Boolean_schema false) ())
