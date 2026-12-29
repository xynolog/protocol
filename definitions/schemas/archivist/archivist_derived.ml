open Xynolog_protocol_schema

let kinds = [ "view"; "entityTypes"; "tagSchemas"; "profiles"; "storageUri" ]

let v =
  Author.table_schema "archivist" "derived"
    (Author.schema
       ~description:
         "definitions/tables/archivist/derived.ml: each kind of file the \
          Archivist makes of the record, in its state directory, and can make \
          again."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "files",
             Author.schema
               ~description:"Each kind of derived file, by its name."
               ~type_:[ Object ]
               ~properties:
                 (List.map
                    (fun kind ->
                      (kind, Author.schema ~ref_:(Author.ref Derived_file.v) ()))
                    kinds)
               ~required:kinds ~additional_properties:(Boolean_schema false) ()
           );
           ( "holes",
             Author.schema
               ~description:"What fills each part of a path that is in braces."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Path_hole.v) ())
               ~min_items:1 () );
         ]
       ~required:[ "$comment"; "files"; "holes" ]
       ~additional_properties:(Boolean_schema false) ())
