open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "Setting"
    (Author.schema ~title:"Setting"
       ~description:
         "One setting the launcher keeps, as xynolog settings shows it."
       ~type_:[ Object ]
       ~properties:
         [
           ( "name",
             Author.schema
               ~description:"Its name, as xynolog settings takes it."
               ~type_:[ String ] () );
           ( "default",
             Author.schema
               ~description:
                 "Whether this is the machine-wide form of a knowledge-base \
                  setting (secret-store --default)."
               ~type_:[ Boolean ] () );
           ( "appliesTo",
             Author.schema
               ~description:
                 "What it applies to: every knowledge base on this machine, or \
                  one."
               ~type_:[ String ]
               ~enum:
                 [ String_literal "machine"; String_literal "knowledge-base" ]
               () );
           ( "values",
             Author.schema
               ~description:
                 "The values in effect, one per line xynolog settings shows."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Setting_line.v) ())
               () );
           ( "settable",
             Author.schema
               ~description:"Whether settings.set and settings.unset change it."
               ~type_:[ Boolean ] () );
           ( "changedBy",
             Author.schema
               ~description:"For one they do not: how it is changed instead."
               ~type_:[ String ] () );
         ]
       ~required:[ "name"; "default"; "appliesTo"; "values"; "settable" ]
       ~additional_properties:(Boolean_schema false) ())
