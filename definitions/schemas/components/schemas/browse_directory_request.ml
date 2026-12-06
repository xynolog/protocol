open Xynolog_protocol_schema

let v =
  Author.component "BrowseDirectoryRequest"
    (Author.schema ~description:"Request to browse a directory listing"
       ~type_:[ Object ]
       ~properties:
         [
           ("path", Author.schema ~type_:[ String ] ());
           ( "sort",
             Author.schema ~type_:[ String ]
               ~enum:
                 [
                   String_literal "name";
                   String_literal "mtime";
                   String_literal "annotationCount";
                 ]
               () );
         ]
       ~required:[ "path" ] ())
