open Xynolog_protocol_schema

let v =
  Author.table_schema "client" "registry"
    (Author.schema
       ~description:
         "client/registry.json: each record a registry of knowledge bases \
          hands its caller, or is handed, as a JSON Schema."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "types",
             Author.schema ~description:"Each record, by its type name."
               ~type_:[ Object ]
               ~additional_properties:
                 (Author.schema ~ref_:(Author.ref Json_schema.v)
                    ~comment:
                      "The record's JSON Schema, by the type name \
                       surface.json's `registry` module gives it: JSON, as it \
                       is given."
                    ())
               ~min_properties:1 () );
         ]
       ~required:[ "$comment"; "types" ]
       ~additional_properties:(Boolean_schema false) ())
