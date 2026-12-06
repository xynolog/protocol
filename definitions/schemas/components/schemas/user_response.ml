open Xynolog_protocol_schema

let v =
  Author.component "UserResponse"
    (Author.schema
       ~description:
         "The authenticated principal, as this knowledge base names it.\n\n\
          The `did` is the identity: it is what the bus stamps on every event, \
          what resource creation is attributed to, and what a client must \
          compare against to recognise its own work in the data. It is the \
          only identifier: a row id would appear nowhere else in the system \
          and correlate with nothing.\n\n\
          The remaining fields exist to be displayed, and all of them come \
          from the token's own claims."
       ~type_:[ Object ]
       ~properties:
         [
           ( "did",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "The authenticated principal's DID: \
                  `did:web:<domain>:agents:<subject>` for an agent, whose \
                  token's `kind` claim is `agent`, and \
                  `did:web:<domain>:users:<subject>` for a person, where the \
                  subject is the issuer claim the knowledge base names its \
                  principals by (`identity.subjectClaim`)."
               () );
           ( "email",
             Author.schema
               ~description:
                 "The address the token carries, when it carries one: an \
                  agent's account need not have one."
               ~type_:[ String; Null ] () );
           ("name", Author.schema ~type_:[ String; Null ] ());
           ("image", Author.schema ~type_:[ String; Null ] ());
           ( "domain",
             Author.schema
               ~description:
                 "The knowledge base's domain: the authority the principal is \
                  named under."
               ~type_:[ String ] () );
         ]
       ~required:[ "did"; "email"; "name"; "image"; "domain" ]
       ())
