open Xynolog_protocol_schema

let v =
  Author.component "KbDescription"
    (Author.schema
       ~description:
         "What a knowledge base says about itself, answered by the Archivist \
          from the committed .xynolog/config.yaml and the working tree it \
          holds. The only source clients use for a knowledge base's name and \
          domain."
       ~type_:[ Object ]
       ~properties:
         [
           ( "name",
             Author.schema
               ~description:
                 "The committed project.name, or the knowledge base \
                  directory's name when it commits no .xynolog/config.yaml."
               ~type_:[ String ] () );
           ( "domain",
             Author.schema
               ~description:
                 "The committed site.domain: the knowledge base's permanent \
                  identity. Its did is 'did:web:' + this domain (kbDid in \
                  @xynolog/core). It names WHICH knowledge base this is, not \
                  which running copy: a local clone and a codespace of one \
                  repo report the same domain, so use it to verify what you \
                  connected to, never to select among copies. A knowledge base \
                  that commits no .xynolog/config.yaml declares none, and is \
                  refused with browse:kb-failed."
               ~type_:[ String ] () );
           ( "gitBranch",
             Author.schema
               ~description:
                 "The working tree's current git branch. Absent when the \
                  knowledge base does not sync git (`git.sync` in its \
                  committed .xynolog/config.yaml), and when its tree is not a \
                  git checkout."
               ~type_:[ String ] () );
         ]
       ~required:[ "name"; "domain" ] ())
