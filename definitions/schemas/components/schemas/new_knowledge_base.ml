open Xynolog_protocol_schema

let v =
  Author.component "NewKnowledgeBase"
    (Author.schema
       ~description:
         "What registering a knowledge base takes: everything a registered one \
          holds but its id, which the client's list makes. It has a did, \
          because registering follows a sign-in: the knowledge base has \
          already said what it is."
       ~type_:[ Object ]
       ~properties:
         [
           ( "label",
             Author.schema
               ~description:
                 "What a person reads the knowledge base as. Once the \
                  knowledge base has described itself, its own name."
               ~type_:[ String ] () );
           ("endpoint", Author.schema ~ref_:(Author.ref Kb_endpoint.v) ());
           ( "did",
             Author.schema ~ref_:(Author.ref Kb_did.v)
               ~description:"The did the knowledge base reported of itself." ()
           );
           ( "lastRead",
             Author.schema ~ref_:(Author.ref Kb_read.v)
               ~description:
                 "The last time the knowledge base described itself. Absent \
                  until it has, in an answer that carried this entry's did."
               () );
         ]
       ~required:[ "label"; "endpoint"; "did" ]
       ())
