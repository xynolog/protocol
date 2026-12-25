open Xynolog_protocol_schema

let v =
  Author.component "AgentSoftware"
    (Author.schema
       ~description:
         "A software peer, the Software branch of Agent: an agent, which is an \
          account as a person is. It is who it is, and nothing else: the model \
          it ran, and how that was set, are its act's `instrument`. Its `name` \
          is no part of what the knowledge base writes: what its issuer calls \
          it is its profile, and readers fill it in, as they do a person's."
       ~type_:[ Object ]
       ~properties:
         [
           ( "@type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "Software" ]
               () );
           ( "@id",
             Author.schema
               ~description:
                 "The agent's DID: did:web:<domain>:agents:<subject>, its \
                  account at the knowledge base's issuer"
               ~type_:[ String ] ~format:Uri () );
           ( "name",
             Author.schema
               ~description:
                 "What the agent is called. ABSENT until resolved: filled in \
                  from its profile when a record is read, as a Person's name \
                  is. Absent also where its issuer has given it no name. Not \
                  parsed."
               ~type_:[ String ] () );
         ]
       ~required:[ "@type"; "@id" ]
       ~additional_properties:(Boolean_schema false) ())
