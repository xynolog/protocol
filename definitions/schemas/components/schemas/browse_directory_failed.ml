open Xynolog_protocol_schema

let v =
  Author.component "BrowseDirectoryFailed"
    (Author.schema
       ~description:
         "The payload of `browse:directory-failed`: a CommandError that names \
          the directory that could not be read."
       ~all_of:
         [
           Author.schema ~ref_:(Author.ref Command_error.v) ();
           Author.schema ~type_:[ Object ]
             ~properties:
               [
                 ( "path",
                   Author.schema ~description:"The path the read was asked for."
                     ~type_:[ String ] () );
               ]
             ~required:[ "path" ] ();
         ]
       ())
