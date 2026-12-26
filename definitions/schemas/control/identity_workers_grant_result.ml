open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "IdentityWorkersGrantResult"
    (Author.schema ~title:"IdentityWorkersGrantResult"
       ~description:
         "The account the worker was let in by, and what whoever runs it needs \
          to have it serve this knowledge base: xynolog worker kb add takes \
          the last three. None of it is secret."
       ~type_:[ Object ]
       ~properties:
         [
           ("worker", Author.schema ~ref_:(Author.ref Identity_worker.v) ());
           ( "created",
             Author.schema
               ~description:
                 "Whether the account is new. false: the name had one, which \
                  now holds this key, and the worker is the same one in the \
                  record."
               ~type_:[ Boolean ] () );
           ("did", Author.schema ~ref_:(Author.ref Kb_did.v) ());
           ( "gateway",
             Author.schema
               ~description:
                 "The base URL the knowledge base's documents state for its \
                  gateway."
               ~type_:[ String ] () );
           ( "clientId",
             Author.schema
               ~description:"The client the worker signs in as there."
               ~type_:[ String ] () );
         ]
       ~required:[ "worker"; "created"; "did"; "gateway"; "clientId" ]
       ~additional_properties:(Boolean_schema false) ())
