open Xynolog_protocol_schema

let v =
  Author.component "BrowseEntityTypesRequest"
    (Author.schema ~description:"Request to browse available entity types"
       ~type_:[ Object ] ~properties:[] ())
