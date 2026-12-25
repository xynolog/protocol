open Xynolog_protocol_schema

let v =
  Author.component "Agent"
    (Author.schema
       ~description:
         "Who did something, or asked for it: a Web Annotation / W3C PROV \
          Agent, identified by its DID and nothing else. Discriminated by \
          @type: Person or Software (named member schemas: AgentPerson, \
          AgentSoftware). The two are peers, and are described alike. What an \
          agent used is no part of who it is: an act says that in its \
          `instrument`."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Agent_person.v) ();
           Author.schema ~ref_:(Author.ref Agent_software.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [ ("Person", Agent_person.v); ("Software", Agent_software.v) ]
            "@type")
       ())
