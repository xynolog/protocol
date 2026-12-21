open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Kb_identity_cases

let v =
  Author.table "kb-identity" "cases" ~stamp
    {
      comment =
        "The knowledge base's identity as every reader must compute it from \
         <dir>/.xynolog/config.yaml, the project file \
         definitions/schemas/kb_identity/project_config.ml holds. Every reader \
         of the file runs every case against the name, domain, DID and \
         resource it reads, and fails on any difference; every SDK runs each \
         case that has a domain against its derivation of the DID and of the \
         resource from it, the resource being the audience the gateway's \
         tokens must carry. `config` null means the file is absent; `refused` \
         true means the file does not hold to \
         definitions/schemas/kb_identity/project_config.ml, and every reader \
         of it refuses it; `name` null means a refused file names nothing; \
         `domain`, `did` and `resource` null mean no identity is declared. Add \
         a case here before changing any reader.";
      cases =
        [
          {
            why = "the shape xynolog init writes";
            dir = "arxiv-kb";
            config =
              Some
                "project:\n\
                \  name: \"ArXiv Research Papers\"\n\n\
                 git:\n\
                \  sync: true\n\n\
                 site:\n\
                \  # Permanent did:web identity for everything this KB mints.\n\
                \  domain: \"example.org:test-kb\"\n\
                \  siteName: \"ArXiv Research Papers\"\n";
            refused = false;
            name = Some "ArXiv Research Papers";
            domain = Some "example.org:test-kb";
            did = Some "did:web:example.org:test-kb";
            resource = Some "https://example.org/test-kb";
          };
          {
            why = "no project file: the directory name, and no identity";
            dir = "bare-kb";
            config = None;
            refused = false;
            name = Some "bare-kb";
            domain = None;
            did = None;
            resource = None;
          };
          {
            why = "plain scalars, and a version, which names nothing";
            dir = "plain-kb";
            config =
              Some
                "project:\n\
                \  name: Plain\n\
                \  version: 0.1.0\n\
                 git:\n\
                \  sync: false\n\
                 site:\n\
                \  domain: example.github.io:plain-kb\n\
                \  siteName: Plain\n";
            refused = false;
            name = Some "Plain";
            domain = Some "example.github.io:plain-kb";
            did = Some "did:web:example.github.io:plain-kb";
            resource = Some "https://example.github.io/plain-kb";
          };
          {
            why = "a comment is not part of the value";
            dir = "comment-kb";
            config =
              Some
                "project:\n\
                \  name: Commented # a note\n\
                 git:\n\
                \  sync: true\n\
                 site:\n\
                \  domain: example.github.io:comment-kb # permanent\n\
                \  siteName: Commented\n";
            refused = false;
            name = Some "Commented";
            domain = Some "example.github.io:comment-kb";
            did = Some "did:web:example.github.io:comment-kb";
            resource = Some "https://example.github.io/comment-kb";
          };
          {
            why = "escapes in a double-quoted value are decoded";
            dir = "escape-kb";
            config =
              Some
                "project:\n\
                \  name: \"A \\\"quoted\\\" KB\"\n\
                 git:\n\
                \  sync: true\n\
                 site:\n\
                \  domain: example.github.io:escape-kb\n\
                \  siteName: Quoted\n";
            refused = false;
            name = Some "A \"quoted\" KB";
            domain = Some "example.github.io:escape-kb";
            did = Some "did:web:example.github.io:escape-kb";
            resource = Some "https://example.github.io/escape-kb";
          };
          {
            why = "a flow mapping is the same mapping";
            dir = "flow-kb";
            config =
              Some
                "project: { name: Flow }\n\
                 git: { sync: true }\n\
                 site: { domain: \"example.github.io:flow-kb\", siteName: Flow }\n";
            refused = false;
            name = Some "Flow";
            domain = Some "example.github.io:flow-kb";
            did = Some "did:web:example.github.io:flow-kb";
            resource = Some "https://example.github.io/flow-kb";
          };
          {
            why = "a multi-segment domain becomes a multi-segment path";
            dir = "deep-kb";
            config =
              Some
                "project:\n\
                \  name: Deep\n\
                 git:\n\
                \  sync: true\n\
                 site:\n\
                \  domain: example.org:group:deep-kb\n\
                \  siteName: Deep\n";
            refused = false;
            name = Some "Deep";
            domain = Some "example.org:group:deep-kb";
            did = Some "did:web:example.org:group:deep-kb";
            resource = Some "https://example.org/group/deep-kb";
          };
          {
            why = "a site without a domain is refused";
            dir = "nodomain-kb";
            config =
              Some
                "project:\n\
                \  name: No Domain\n\
                 git:\n\
                \  sync: true\n\
                 site:\n\
                \  siteName: No Domain\n";
            refused = true;
            name = None;
            domain = None;
            did = None;
            resource = None;
          };
          {
            why =
              "a domain with white space in it is refused: no DID holds it, \
               and it would be stamped into every event the knowledge base \
               records";
            dir = "spaced-domain-kb";
            config =
              Some
                "project:\n\
                \  name: Spaced\n\
                 git:\n\
                \  sync: true\n\
                 site:\n\
                \  domain: \"example.github.io:spaced kb\"\n\
                \  siteName: Spaced\n";
            refused = true;
            name = None;
            domain = None;
            did = None;
            resource = None;
          };
          {
            why =
              "a domain with an escape in lower case is refused: a DID has one \
               spelling, and two copies of a knowledge base that spelled \
               theirs apart would be two knowledge bases";
            dir = "lower-spelled-kb";
            config =
              Some
                "project:\n\
                \  name: Refused\n\
                 git:\n\
                \  sync: true\n\
                 site:\n\
                \  domain: \"localhost%3a4000:lower-spelled-kb\"\n\
                \  siteName: Refused\n";
            refused = true;
            name = None;
            domain = None;
            did = None;
            resource = None;
          };
          {
            why =
              "a domain with a letter escaped is refused: a letter is written \
               as itself";
            dir = "letter-spelled-kb";
            config =
              Some
                "project:\n\
                \  name: Refused\n\
                 git:\n\
                \  sync: true\n\
                 site:\n\
                \  domain: \"example.github.io:%6Cetter-spelled-kb\"\n\
                \  siteName: Refused\n";
            refused = true;
            name = None;
            domain = None;
            did = None;
            resource = None;
          };
          {
            why =
              "a domain with a character outside ASCII is refused: it is \
               percent-encoded";
            dir = "unescaped-kb";
            config =
              Some
                "project:\n\
                \  name: Refused\n\
                 git:\n\
                \  sync: true\n\
                 site:\n\
                \  domain: \"bücher.example:unescaped-kb\"\n\
                \  siteName: Refused\n";
            refused = true;
            name = None;
            domain = None;
            did = None;
            resource = None;
          };
          {
            why = "a domain with an empty part is refused";
            dir = "empty-part-kb";
            config =
              Some
                "project:\n\
                \  name: Refused\n\
                 git:\n\
                \  sync: true\n\
                 site:\n\
                \  domain: \"example.github.io::empty-part-kb\"\n\
                \  siteName: Refused\n";
            refused = true;
            name = None;
            domain = None;
            did = None;
            resource = None;
          };
          {
            why =
              "a domain with a `/` in it is refused: `:` keeps its parts apart";
            dir = "slash-kb";
            config =
              Some
                "project:\n\
                \  name: Refused\n\
                 git:\n\
                \  sync: true\n\
                 site:\n\
                \  domain: \"example.github.io/slash-kb\"\n\
                \  siteName: Refused\n";
            refused = true;
            name = None;
            domain = None;
            did = None;
            resource = None;
          };
          {
            why = "an empty name is refused";
            dir = "empty-name-kb";
            config =
              Some
                "project:\n\
                \  name: \"\"\n\
                 git:\n\
                \  sync: true\n\
                 site:\n\
                \  domain: example.github.io:empty-name-kb\n\
                \  siteName: Empty\n";
            refused = true;
            name = None;
            domain = None;
            did = None;
            resource = None;
          };
          {
            why = "a sync written as text is refused";
            dir = "text-sync-kb";
            config =
              Some
                "project:\n\
                \  name: Text Sync\n\
                 git:\n\
                \  sync: \"yes\"\n\
                 site:\n\
                \  domain: example.github.io:text-sync-kb\n\
                \  siteName: Text Sync\n";
            refused = true;
            name = None;
            domain = None;
            did = None;
            resource = None;
          };
          {
            why = "a key the schema does not name is refused";
            dir = "misspelled-kb";
            config =
              Some
                "project:\n\
                \  name: Misspelled\n\
                 git:\n\
                \  sync: true\n\
                 site:\n\
                \  domian: example.github.io:misspelled-kb\n\
                \  siteName: Misspelled\n";
            refused = true;
            name = None;
            domain = None;
            did = None;
            resource = None;
          };
          {
            why = "a file that is not YAML is refused";
            dir = "broken-kb";
            config = Some "project: [\n";
            refused = true;
            name = None;
            domain = None;
            did = None;
            resource = None;
          };
        ];
    }
