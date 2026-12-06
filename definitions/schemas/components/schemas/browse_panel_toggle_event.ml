open Xynolog_protocol_schema

let v =
  Author.component "BrowsePanelToggleEvent"
    (Author.schema ~description:"Emitted when a browse panel is toggled"
       ~type_:[ Object ]
       ~properties:[ ("panel", Author.schema ~type_:[ String ] ()) ]
       ~required:[ "panel" ] ())
