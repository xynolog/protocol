open Xynolog_protocol_schema

let v =
  Author.component "Agent"
    (Author.schema
       ~description:
         "Web Annotation / W3C PROV Agent. Discriminated by @type — Person, \
          Organization, or Software (named member schemas: AgentPerson, \
          AgentOrganization, AgentSoftware). Software peers are first-class \
          participants, not a sub-class of Person."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Agent_person.v) ();
           Author.schema ~ref_:(Author.ref Agent_organization.v) ();
           Author.schema ~ref_:(Author.ref Agent_software.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                ("Person", Agent_person.v);
                ("Organization", Agent_organization.v);
                ("Software", Agent_software.v);
              ]
            "@type")
       ())
