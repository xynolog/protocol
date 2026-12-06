open Xynolog_protocol_schema

let v =
  Author.component "SettingsLocaleChangedEvent"
    (Author.schema ~description:"Emitted when the UI locale setting changes"
       ~type_:[ Object ]
       ~properties:[ ("locale", Author.schema ~type_:[ String ] ()) ]
       ~required:[ "locale" ] ())
