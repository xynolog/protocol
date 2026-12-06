open Xynolog_protocol_schema

let v =
  Author.component "SettingsHoverDelayChangedEvent"
    (Author.schema ~description:"Emitted when the hover delay setting changes"
       ~type_:[ Object ]
       ~properties:
         [
           ( "hoverDelayMs",
             Author.schema ~type_:[ Integer ] ~minimum:0.
               ~maximum:9007199254740991. () );
         ]
       ~required:[ "hoverDelayMs" ] ())
