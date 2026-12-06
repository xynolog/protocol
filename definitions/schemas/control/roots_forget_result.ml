open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "RootsForgetResult"
    (Author.schema ~title:"RootsForgetResult"
       ~description:
         "A forgotten registry row. Only the row is removed: no file of the \
          clone, and none of its persistent stack state."
       ~type_:[ Object ]
       ~properties:
         [
           ( "path",
             Author.schema ~description:"The forgotten root's path."
               ~type_:[ String ] () );
           ( "directoryMissing",
             Author.schema
               ~description:"Whether its directory was already gone."
               ~type_:[ Boolean ] () );
           ( "persistentState",
             Author.schema
               ~description:
                 "The key whose persistent stack state remains, when some does \
                  and no surviving root shares its DID: xynolog clean --root \
                  <key> removes it."
               ~type_:[ String ] () );
         ]
       ~required:[ "path"; "directoryMissing" ]
       ~additional_properties:(Boolean_schema false) ())
