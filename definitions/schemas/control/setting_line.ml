open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "SettingLine"
    (Author.schema ~title:"SettingLine"
       ~description:
         "One value of a setting, and where it came from, as xynolog settings \
          shows it. A secret's value is never one: a secret setting shows \
          where the value is kept."
       ~type_:[ Object ]
       ~properties:
         [
           ( "value",
             Author.schema ~description:"The value in effect." ~type_:[ String ]
               () );
           ( "source",
             Author.schema
               ~description:
                 "Where it came from: a record, a document, the default."
               ~type_:[ String ] () );
         ]
       ~required:[ "value"; "source" ]
       ~additional_properties:(Boolean_schema false) ())
