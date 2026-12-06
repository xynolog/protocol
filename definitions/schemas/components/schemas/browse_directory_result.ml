open Xynolog_protocol_schema

let v =
  Author.component "BrowseDirectoryResult"
    (Author.schema ~description:"Result of browsing a directory listing"
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema
               ~ref_:(Author.ref Browse_directory_result_response.v)
               () );
         ]
       ~required:[ "response" ] ())
