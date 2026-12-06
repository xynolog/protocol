open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "SettingsListParams"
    (Author.schema ~title:"SettingsListParams"
       ~description:"settings.list's params." ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Api_version.v)
               ~description:
                 "The version of the control API the request is written to."
               () );
           ( "root",
             Author.schema
               ~description:
                 "A knowledge base's clone, by path or by the basename of a \
                  registered root, as --root takes it. Absent: the clone the \
                  control server was started in."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:[ "apiVersion" ] ~additional_properties:(Boolean_schema false)
       ())
