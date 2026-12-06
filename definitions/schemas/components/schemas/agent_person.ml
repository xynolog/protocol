open Xynolog_protocol_schema

let v =
  Author.component "AgentPerson"
    (Author.schema
       ~description:"A human participant — the Person branch of Agent."
       ~type_:[ Object ]
       ~properties:
         [
           ( "@type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "Person" ]
               () );
           ( "@id",
             Author.schema
               ~description:
                 "DID-shaped identifier (e.g. did:web:host:users:email%40host)"
               ~type_:[ String ] ~format:Uri () );
           ( "name",
             Author.schema
               ~description:
                 "Display name. ABSENT until resolved: a Person is identified \
                  by `@id` and nothing else, and what they are called is \
                  recorded once per change on the knowledge base's own log and \
                  filled in when a record is read. An artifact therefore never \
                  freezes a name, which is what lets a correction reach every \
                  artifact its subject ever wrote. Absent also means genuinely \
                  unknown — a DID this knowledge base has no profile for."
               ~type_:[ String ] () );
           ("nickname", Author.schema ~type_:[ String ] ());
           ("email", Author.schema ~type_:[ String ] ());
           ("email_sha1", Author.schema ~type_:[ String ] ());
           ("homepage", Author.schema ~type_:[ String ] ());
         ]
       ~required:[ "@type" ] ~additional_properties:(Boolean_schema true) ())
