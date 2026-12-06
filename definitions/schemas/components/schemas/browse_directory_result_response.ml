open Xynolog_protocol_schema

let v =
  Author.component "BrowseDirectoryResultResponse"
    (Author.schema
       ~description:
         "A listing of a directory of the working tree, as the Archivist \
          answers `browse:directory-requested` with it \
          (contract/ARCHIVIST.md)."
       ~type_:[ Object ]
       ~properties:
         [
           ( "path",
             Author.schema
               ~description:
                 "The directory path that was listed, relative to project root"
               ~type_:[ String ] () );
           ( "entries",
             Author.schema ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Directory_entry.v) ())
               () );
         ]
       ~required:[ "path"; "entries" ]
       ~additional_properties:(Boolean_schema false) ())
