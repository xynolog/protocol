open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "SettingsUnsetParams"
    (Author.schema ~title:"SettingsUnsetParams"
       ~description:"settings.unset's params." ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Api_version.v)
               ~description:
                 "The version of the control API the request is written to."
               () );
           ( "name",
             Author.schema
               ~description:"The setting, as xynolog settings names it."
               ~type_:[ String ] ~min_length:1 () );
           ( "default",
             Author.schema
               ~description:
                 "The machine-wide form of a knowledge-base setting: --default."
               ~type_:[ Boolean ] () );
           ( "root",
             Author.schema
               ~description:
                 "A knowledge base's clone, by path or by the basename of a \
                  registered root, as --root takes it. Absent: the clone the \
                  control server was started in."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:[ "apiVersion"; "name" ]
       ~additional_properties:(Boolean_schema false) ())
