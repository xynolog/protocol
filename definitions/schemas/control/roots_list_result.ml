open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "RootsListResult"
    (Author.schema ~title:"RootsListResult"
       ~description:
         "Every knowledge base this machine knows, as xynolog roots lists \
          them: the local roots first, then the codespace stacks."
       ~type_:[ Object ]
       ~properties:
         [
           ( "roots",
             Author.schema ~description:"Each root." ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Root.v) ())
               () );
           ( "warnings",
             Author.schema
               ~description:
                 "What xynolog roots warns of without failing: an invalid \
                  XYNOLOG_ROOT, a clone whose project file is refused."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
         ]
       ~required:[ "roots" ] ~additional_properties:(Boolean_schema false) ())
