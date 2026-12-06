open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "CodespaceRoot"
    (Author.schema ~title:"CodespaceRoot"
       ~description:
         "A codespace root: a codespace stack recorded on this machine."
       ~type_:[ Object ]
       ~properties:
         [
           ( "placement",
             Author.schema
               ~description:
                 "Its stack runs in a GitHub codespace whose knowledge base is \
                  forwarded here."
               ~type_:[ String ]
               ~enum:[ String_literal "codespace" ]
               () );
           ( "repo",
             Author.schema
               ~ref_:(Author.ref_at Discovered_kb.v "/properties/repo")
               () );
           ( "codespace",
             Author.schema ~description:"The codespace's name."
               ~type_:[ String ] () );
           ( "registered",
             Author.schema
               ~description:"Whether the registry (roots.json) records it."
               ~type_:[ Boolean ] () );
           ( "running",
             Author.schema
               ~description:"Whether a stack of it is recorded on this machine."
               ~type_:[ Boolean ] () );
           ( "did",
             Author.schema
               ~ref_:(Author.ref_at Discovered_kb.v "/properties/did")
               () );
           ( "siteName",
             Author.schema
               ~ref_:(Author.ref_at Discovered_kb.v "/properties/siteName")
               () );
           ( "codespaceState",
             Author.schema
               ~description:
                 "GitHub's word for the codespace's state (Available, \
                  Shutdown), when gh answered."
               ~type_:[ String ] () );
           ( "forwardPort",
             Author.schema
               ~description:
                 "The port on this machine its knowledge base is forwarded to, \
                  when one is recorded."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ( "forwarded",
             Author.schema ~description:"Whether the recorded forward is alive."
               ~type_:[ Boolean ] () );
           ( "reachable",
             Author.schema
               ~description:
                 "Whether its knowledge base answers through the forward."
               ~type_:[ Boolean ] () );
         ]
       ~required:[ "placement"; "repo"; "codespace"; "registered"; "running" ]
       ~additional_properties:(Boolean_schema false) ())
