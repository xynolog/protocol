open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "SettingsPathResult"
    (Author.schema ~title:"SettingsPathResult"
       ~description:
         "Where a machine document is. When there is none, it is written from \
          the launcher's catalog first, as a start writes it; one that does \
          not hold is refused, as a start refuses it."
       ~type_:[ Object ]
       ~properties:
         [
           ( "path",
             Author.schema ~description:"The document's path." ~type_:[ String ]
               () );
         ]
       ~required:[ "path" ] ~additional_properties:(Boolean_schema false) ())
