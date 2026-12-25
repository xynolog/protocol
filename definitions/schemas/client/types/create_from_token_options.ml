open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "CreateFromTokenOptions"
    (Author.schema ~title:"CreateFromTokenOptions"
       ~description:
         "What creating a resource from a clone token is told: the token, the \
          clone's name and text, where its text goes, what it was made with, \
          and whether the source is archived once the clone exists."
       ~type_:[ Object ]
       ~properties:
         [
           ( "token",
             Author.schema
               ~ref_:
                 (Author.ref_at Yield_clone_create_command.v "/properties/token")
               () );
           ( "name",
             Author.schema
               ~ref_:
                 (Author.ref_at Yield_clone_create_command.v "/properties/name")
               () );
           ( "content",
             Author.schema
               ~description:"The clone's text, uploaded as its content."
               ~type_:[ String ] () );
           ( "storageUri",
             Author.schema
               ~ref_:(Author.ref_at Resource_upload.v "/properties/storageUri")
               () );
           ( "instrument",
             Author.schema
               ~ref_:
                 (Author.ref_at Yield_clone_create_command.v
                    "/properties/instrument")
               () );
           ( "archiveOriginal",
             Author.schema
               ~ref_:
                 (Author.ref_at Yield_clone_create_command.v
                    "/properties/archiveOriginal")
               () );
         ]
       ~required:[ "token"; "name"; "content"; "storageUri" ]
       ~additional_properties:(Boolean_schema false) ())
