open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "SettingsListResult"
    (Author.schema ~title:"SettingsListResult"
       ~description:
         "Every setting the launcher keeps: the machine's, then the knowledge \
          base's."
       ~type_:[ Object ]
       ~properties:
         [
           ( "root",
             Author.schema
               ~description:
                 "The knowledge base whose settings are listed, when one \
                  resolved."
               ~type_:[ String ] () );
           ( "unresolved",
             Author.schema
               ~description:
                 "Why no knowledge base resolved, when none did: its settings \
                  are not listed."
               ~type_:[ String ] () );
           ( "settings",
             Author.schema ~description:"Each setting." ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Setting.v) ())
               () );
         ]
       ~required:[ "settings" ] ~additional_properties:(Boolean_schema false) ())
