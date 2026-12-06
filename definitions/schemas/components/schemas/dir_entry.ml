open Xynolog_protocol_schema

let v =
  Author.component "DirEntry"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "dir" ] ()
           );
           ( "name",
             Author.schema ~description:"Entry name (basename)"
               ~type_:[ String ] () );
           ( "path",
             Author.schema ~description:"Path relative to project root"
               ~type_:[ String ] () );
           ( "mtime",
             Author.schema ~description:"Last modified time (ISO 8601)"
               ~type_:[ String ] ~format:Date_time () );
         ]
       ~required:[ "type"; "name"; "path"; "mtime" ]
       ~additional_properties:(Boolean_schema false) ())
