open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "KnowledgeBaseStatus"
    (Author.schema ~title:"KnowledgeBaseStatus"
       ~description:
         "One knowledge base's stack as xynolog status reads it: what it is, \
          where it runs, and each of its own services. The services every \
          knowledge base shares are reported once, in the snapshot's shared \
          list."
       ~type_:[ Object ]
       ~properties:
         [
           ( "name",
             Author.schema
               ~description:
                 "What the snapshot calls the knowledge base: the last segment \
                  of its DID, or the whole DID where two would share one, or \
                  its key."
               ~type_:[ String ] () );
           ( "key",
             Author.schema
               ~description:
                 "The knowledge base's key on this machine, which names its \
                  containers and its state."
               ~type_:[ String ] () );
           ( "recorded",
             Author.schema
               ~description:
                 "Whether a stack of it is recorded. When none is, its \
                  services are found by name."
               ~type_:[ Boolean ] () );
           ("placement", Author.schema ~ref_:(Author.ref Kb_placement.v) ());
           ( "root",
             Author.schema ~description:"Its clone, for a local stack."
               ~type_:[ String ] () );
           ( "repo",
             Author.schema
               ~ref_:(Author.ref_at Discovered_kb.v "/properties/repo")
               () );
           ( "did",
             Author.schema
               ~ref_:(Author.ref_at Discovered_kb.v "/properties/did")
               () );
           ( "siteName",
             Author.schema
               ~ref_:(Author.ref_at Discovered_kb.v "/properties/siteName")
               () );
           ( "identityError",
             Author.schema
               ~description:
                 "Why its identity could not be read from its clone, when it \
                  could not."
               ~type_:[ String ] () );
           ( "kb",
             Author.schema
               ~ref_:(Author.ref Discovered_kb.v)
               ~description:
                 "The knowledge base at its address on this machine. Absent \
                  when no stack of it is recorded, when it has no identity, \
                  when a codespace's is not forwarded here, and when another \
                  stack holds the address."
               () );
           ( "runtime",
             Author.schema ~ref_:(Author.ref Runtime.v)
               ~description:"The runtime its record names." () );
           ( "startsUnder",
             Author.schema ~ref_:(Author.ref Runtime.v)
               ~description:
                 "The runtime a start of it that names none would use: the one \
                  its record names, else the machine's choice \
                  (runtimes.status's chosen). Absent for a codespace's, and \
                  when there is none."
               () );
           ( "gateway",
             Author.schema
               ~description:"The base URL of its gateway, from its record."
               ~type_:[ String ] () );
           ( "secretStore",
             Author.schema
               ~description:
                 "Where the values the launcher generates for it are kept, as \
                  xynolog settings secret-store describes it."
               ~type_:[ String ] () );
           ( "lan",
             Author.schema
               ~description:
                 "This machine's address on the network, when the stack is \
                  started with network lan."
               ~type_:[ String ] () );
           ( "starting",
             Author.schema
               ~description:
                 "Whether a xynolog start of it holds its start lock: its \
                  services are not ready, whatever they report."
               ~type_:[ Boolean ] () );
           ("session", Author.schema ~ref_:(Author.ref Session.v) ());
           ( "healthy",
             Author.schema
               ~description:
                 "Whether each of its counted services, and the issuer it \
                  signs in at, answers."
               ~type_:[ Boolean ] () );
           ( "services",
             Author.schema
               ~description:
                 "Its own services, group by group, then the issuer it signs \
                  in at. Empty for a codespace's, whose services its own \
                  launcher reports."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Service_status.v) ())
               () );
           ( "workload",
             Author.schema
               ~ref_:(Author.ref Workload_status.v)
               ~description:
                 "The ledger and job queue readings the launcher can attribute \
                  to this knowledge base. A missing reading means the \
                  Collector has not reported that metric, not that its value \
                  is zero."
               () );
         ]
       ~required:
         [
           "name";
           "key";
           "recorded";
           "placement";
           "starting";
           "healthy";
           "services";
         ]
       ~additional_properties:(Boolean_schema false) ())
