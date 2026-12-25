open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "PutGivenTextRequest"
    (Author.schema ~title:"PutGivenTextRequest"
       ~description:
         "What uploading a text a model is given is handed: its bytes, and \
          which text it is. GivenTextUpload is the multipart body the content \
          transport sends of it."
       ~type_:[ Object ]
       ~properties:
         [
           ( "madeAs",
             Author.schema
               ~ref_:(Author.ref_at Given_text_upload.v "/properties/madeAs")
               () );
           ( "file",
             Author.schema ~ref_:(Author.ref Byte_source.v)
               ~description:
                 "The text's bytes, opened for each sending of the upload."
               () );
         ]
       ~required:[ "madeAs"; "file" ]
       ~additional_properties:(Boolean_schema false) ())
