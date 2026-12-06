open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "AboutResult"
    (Author.schema ~title:"AboutResult"
       ~description:
         "What the launcher is. A client asks this first, to learn whether it \
          speaks to the launcher it found."
       ~type_:[ Object ]
       ~properties:
         [
           ( "version",
             Author.schema
               ~description:
                 "The version stamped into the launcher at build. Absent from \
                  a development build, which states none."
               ~type_:[ String ] () );
           ( "development",
             Author.schema
               ~description:
                 "Whether this is a development build: one with no version \
                  stamped."
               ~type_:[ Boolean ] () );
           ( "commit",
             Author.schema
               ~description:"The commit it was built from, when stamped."
               ~type_:[ String ] () );
           ( "built",
             Author.schema ~description:"When it was built, when stamped."
               ~type_:[ String ] () );
           ( "apiVersions",
             Author.schema
               ~description:
                 "Each version of the control API it speaks. A client that \
                  speaks none of them stops here."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
           ( "imageRegistry",
             Author.schema
               ~description:"The registry its catalog's images come from."
               ~type_:[ String ] () );
           ( "runtimes",
             Author.schema
               ~description:
                 "Each container runtime it drives, in the order it prefers \
                  them, and whether this machine has it."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Runtime_state.v) ())
               () );
         ]
       ~required:[ "development"; "apiVersions"; "imageRegistry"; "runtimes" ]
       ~additional_properties:(Boolean_schema false) ())
