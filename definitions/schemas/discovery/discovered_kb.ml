open Xynolog_protocol_schema

let v =
  Author.schema_file "discovery" "DiscoveredKB"
    (Author.schema ~title:"DiscoveredKB"
       ~description:
         "One knowledge base the Xynolog launcher manages on this machine, as \
          published in the discovery document (see DiscoveryDocument). \
          Endpoints and identity only — never credentials; login remains the \
          consumer's per-KB business."
       ~type_:[ Object ]
       ~properties:
         [
           ( "host",
             Author.schema
               ~description:
                 "Hostname the KB is reachable on from this machine (always \
                  \"localhost\" — local stacks bind locally and codespace KBs \
                  arrive through a local port forward)"
               ~type_:[ String ] () );
           ( "port",
             Author.schema
               ~description:
                 "Local TCP port of the KB's API (the gateway port for a local \
                  stack; the allocated forward port for a codespace stack)"
               ~type_:[ Integer ] ~minimum:1. ~maximum:65535. () );
           ( "placement",
             Author.schema
               ~ref_:(Author.ref Kb_placement.v)
               ~description:
                 "Where the stack actually runs. \"local\": containers on this \
                  machine. \"codespace\": a GitHub-hosted VM whose KB is \
                  port-forwarded here."
               () );
           ( "repo",
             Author.schema
               ~description:
                 "owner/name GitHub slug — present for codespace placements, \
                  where the repo is the stack's identity"
               ~type_:[ String ] () );
           ( "did",
             Author.schema ~ref_:(Author.ref Kb_did.v)
               ~description:
                 "The KB's did:web identifier, from its committed \
                  .xynolog/config.yaml — \"did:web:\" + its site.domain, \
                  verbatim. REQUIRED: a KB that declares no domain has no \
                  identity to publish, and the launcher refuses to start it \
                  rather than inventing or defaulting one. NOT unique within a \
                  document: a did names the knowledge base, not a running copy \
                  of it, so a local clone and a codespace of the same repo \
                  legitimately share one and both are published. host:port is \
                  the unique field (at most one entry per address), so \
                  consumers look up by ADDRESS and use the did to VERIFY that \
                  the copy they reached is the KB they meant — an address \
                  alone cannot say which KB is which, and an identity alone \
                  cannot say which copy."
               () );
           ( "siteName",
             Author.schema
               ~description:
                 "Human-readable site name from the KB's .xynolog/config.yaml \
                  (site.siteName), for display"
               ~type_:[ String ] () );
           ( "managedBy",
             Author.schema
               ~description:
                 "The agent that owns this entry's lifecycle (the launcher \
                  writes \"xynolog-launcher\"). Consumers treat managed \
                  entries as authoritative for themselves — upsert on \
                  appearance, remove on disappearance — and never touch \
                  entries they did not write."
               ~type_:[ String ] () );
         ]
       ~required:[ "host"; "port"; "placement"; "did"; "managedBy" ]
       ())
