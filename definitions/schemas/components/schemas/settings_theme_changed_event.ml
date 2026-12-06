open Xynolog_protocol_schema

let v =
  Author.component "SettingsThemeChangedEvent"
    (Author.schema ~description:"Emitted when the UI theme setting changes"
       ~type_:[ Object ]
       ~properties:
         [
           ( "theme",
             Author.schema ~type_:[ String ]
               ~enum:
                 [
                   String_literal "light";
                   String_literal "dark";
                   String_literal "system";
                 ]
               () );
         ]
       ~required:[ "theme" ] ())
