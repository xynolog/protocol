open Xynolog_protocol_schema

let v =
  Author.component "BrowseKbResult"
    (Author.schema ~description:"Result of browse:kb-requested"
       ~type_:[ Object ]
       ~properties:
         [ ("response", Author.schema ~ref_:(Author.ref Kb_description.v) ()) ]
       ~required:[ "response" ] ())
