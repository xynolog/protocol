open Xynolog_protocol_schema

let v =
  Author.component "BrowseTagSchemasRequest"
    (Author.schema ~description:"Request to browse registered tag schemas"
       ~type_:[ Object ] ~properties:[] ())
