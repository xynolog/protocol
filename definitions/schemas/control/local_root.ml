open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "LocalRoot"
    (Author.schema ~title:"LocalRoot"
       ~description:
         "A local root: a clone of a knowledge base on this machine, \
          registered, with a stack recorded, or both."
       ~type_:[ Object ]
       ~properties:
         [
           ( "placement",
             Author.schema ~description:"Its stack runs on this machine."
               ~type_:[ String ] ~enum:[ String_literal "local" ] () );
           ( "path",
             Author.schema ~description:"The clone's path." ~type_:[ String ] ()
           );
           ( "present",
             Author.schema
               ~description:
                 "Whether the directory exists. A registered root whose \
                  directory is gone is kept, and says so."
               ~type_:[ Boolean ] () );
           ( "current",
             Author.schema
               ~description:
                 "How the control server's own directory selects it, when it \
                  does — standing in it (cwd), or XYNOLOG_ROOT."
               ~type_:[ String ]
               ~enum:[ String_literal "cwd"; String_literal "xynolog-root" ]
               () );
           ( "registered",
             Author.schema
               ~description:"Whether the registry (roots.json) records it."
               ~type_:[ Boolean ] () );
           ( "recorded",
             Author.schema
               ~description:
                 "Whether a stack of it is recorded on this machine, whether \
                  or not any of its containers run. status.snapshot says \
                  whether it runs."
               ~type_:[ Boolean ] () );
           ( "lastUsed",
             Author.schema
               ~description:
                 "When a command last used it, in RFC 3339, as the registry \
                  records it."
               ~type_:[ String ] () );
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
           ( "config",
             Author.schema
               ~description:
                 "The Inference document a start of it runs, as the registry \
                  records it."
               ~type_:[ String ] () );
           ( "configs",
             Author.schema
               ~description:
                 "When its directory is present: the Inference documents its \
                  clone has, as start --config names them."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
         ]
       ~required:[ "placement"; "path"; "present"; "registered"; "recorded" ]
       ~additional_properties:(Boolean_schema false) ())
