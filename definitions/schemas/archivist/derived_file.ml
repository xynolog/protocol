open Xynolog_protocol_schema

let v =
  Author.schema_file "archivist" "DerivedFile"
    (Author.schema
       ~description:
         "One kind of file the Archivist makes of the record and can make \
          again, as definitions/tables/archivist/derived.ml lists them. Each \
          is JSON indented by two spaces."
       ~type_:[ Object ]
       ~properties:
         [
           ( "what",
             Author.schema ~description:"What a file of the kind is, in prose."
               ~type_:[ String ] ~pattern:"\\S" () );
           ( "path",
             Author.schema
               ~description:
                 "Its whole path from the state directory, `/`-separated. What \
                  fills each part in braces is in the table's `holes`."
               ~type_:[ String ] ~min_length:1 () );
           ( "shardedBy",
             Author.schema
               ~description:
                 "The key whose shard is in the path: a resource's id, or a \
                  storage-uri entry's `uri`. Absent where the path has no \
                  shard."
               ~type_:[ String ]
               ~enum:[ String_literal "resourceId"; String_literal "uri" ]
               () );
           ( "schema",
             Author.schema ~ref_:(Author.ref Json_schema.v)
               ~description:"The schema its value is." () );
         ]
       ~required:[ "what"; "path"; "schema" ]
       ~additional_properties:(Boolean_schema false) ())
