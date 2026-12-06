open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "Target"
    (Author.schema ~title:"Target"
       ~description:
         "Which knowledge base an operation acts on: a local clone's stack, or \
          a codespace's. The launcher resolves it as the command line resolves \
          --root and --repo, and refuses a choice it would have to guess."
       ~type_:[ Object ]
       ~properties:
         [
           ( "kind",
             Author.schema
               ~ref_:(Author.ref Kb_placement.v)
               ~description:
                 "Where the stack runs: on this machine (local), or on a \
                  GitHub codespace whose knowledge base is forwarded here \
                  (codespace)."
               () );
           ( "root",
             Author.schema
               ~description:
                 "For a local target: the knowledge base's clone, by path or \
                  by the basename of a registered root, as --root takes it. \
                  Absent: the local stack the command line chooses with \
                  --runtime, standing where the control server was started."
               ~type_:[ String ] ~min_length:1 () );
           ( "repo",
             Author.schema
               ~description:
                 "For a codespace target: the GitHub repository, as --repo \
                  takes it."
               ~type_:[ String ] ~pattern:"^[^/\\s]+/[^/\\s]+$" () );
         ]
       ~required:[ "kind" ] ~additional_properties:(Boolean_schema false)
       ~one_of:
         [
           Author.schema
             ~properties:
               [ ("kind", Author.schema ~const:(String_literal "local") ()) ]
             ~not_:(Author.schema ~required:[ "repo" ] ())
             ();
           Author.schema
             ~properties:
               [
                 ("kind", Author.schema ~const:(String_literal "codespace") ());
               ]
             ~required:[ "repo" ]
             ~not_:(Author.schema ~required:[ "root" ] ())
             ();
         ]
       ())
