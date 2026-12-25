open Xynolog_protocol_schema

let v =
  Author.schema_file "worker" "WorkerKnowledgeBaseConfig"
    (Author.schema
       ~description:
         "One knowledge base a worker does jobs for: which it is, where its \
          gateway is, the account the worker signs in as there, and the \
          engines it offers it. The worker signs in, confirms the knowledge \
          base and claims at each knowledge base apart from every other."
       ~type_:[ Object ]
       ~properties:
         [
           ( "domain",
             Author.schema
               ~description:
                 "The knowledge base's did:web domain, as it answers \
                  `browse:kb-requested`: which knowledge base this is. The \
                  worker confirms it there before it claims, and refuses a \
                  knowledge base that answers another domain, or none."
               ~type_:[ String ] ~min_length:1 () );
           ( "gatewayUrl",
             Author.schema
               ~description:
                 "The URL the worker reaches the knowledge base's gateway at: \
                  its route to the bus and to a resource's bytes, and the only \
                  address of the knowledge base it holds."
               ~type_:[ String ] ~min_length:1 () );
           ( "identity",
             Author.schema
               ~description:
                 "Where the worker signs in for this knowledge base, and as \
                  which client."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "issuer",
                     Author.schema
                       ~description:
                         "The issuer URL, exactly as tokens carry it in `iss`."
                       ~type_:[ String ] ~min_length:1 () );
                   ( "clientId",
                     Author.schema
                       ~description:
                         "The client the issuer holds the public half of the \
                          worker's key on: the worker's account at this \
                          knowledge base. What the worker is called there is \
                          the `name` the issuer puts in that account's token."
                       ~type_:[ String ] ~min_length:1 () );
                 ]
               ~required:[ "issuer"; "clientId" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "engines",
             Author.schema
               ~description:
                 "The engines the worker offers this knowledge base, and the \
                  jobs it does with each: its own choice, on its own \
                  providers' keys. It claims each engine's jobs there for it, \
                  so a job no engine here is used for is not claimed at this \
                  knowledge base."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~ref_:(Author.ref Worker_engine_config.v) ())
               ~min_items:1 () );
         ]
       ~required:[ "domain"; "gatewayUrl"; "identity"; "engines" ]
       ~additional_properties:(Boolean_schema false) ())
