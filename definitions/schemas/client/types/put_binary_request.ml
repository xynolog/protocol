open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "PutBinaryRequest"
    (Author.schema ~title:"PutBinaryRequest"
       ~description:
         "What uploading a resource is handed: its bytes, what the upload \
          states of them, and, for a clone, its token. Each member is as a \
          caller holds it; ResourceUpload is the multipart body the content \
          transport sends of it."
       ~type_:[ Object ]
       ~properties:
         ([
            ( "name",
              Author.schema
                ~ref_:(Author.ref_at Resource_upload.v "/properties/name")
                () );
            ( "file",
              Author.schema ~ref_:(Author.ref Byte_source.v)
                ~description:
                  "The bytes of the resource's display, opened for each \
                   sending of the upload: the multipart body's `file` part \
                   each time."
                () );
            ( "format",
              Author.schema
                ~ref_:(Author.ref_at Resource_upload.v "/properties/format")
                () );
            ( "storageUri",
              Author.schema
                ~ref_:(Author.ref_at Resource_upload.v "/properties/storageUri")
                () );
            ( "language",
              Author.schema
                ~ref_:(Author.ref_at Resource_upload.v "/properties/language")
                () );
            ( "representations",
              Author.schema
                ~description:
                  "Further files of the resource, beside the display: the \
                   multipart body's `representation` parts and its \
                   `representationFields`."
                ~type_:[ Array ]
                ~items:
                  (Author.schema
                     ~ref_:(Author.ref Put_representation_request.v)
                     ())
                () );
            ( "entityTypes",
              Author.schema
                ~ref_:
                  (Author.ref_at Yield_create_command.v
                     "/properties/entityTypes")
                () );
            ( "sourceAnnotationId",
              Author.schema ~ref_:(Author.ref Annotation_id.v) () );
            ( "sourceResourceId",
              Author.schema ~ref_:(Author.ref Resource_id.v) () );
            ( "generationPrompt",
              Author.schema
                ~ref_:
                  (Author.ref_at Resource_upload.v
                     "/properties/generationPrompt")
                () );
            ( "originatedFrom",
              Author.schema ~ref_:(Author.ref Resource_origin.v) () );
            ( "instrument",
              Author.schema
                ~ref_:
                  (Author.ref_at Yield_create_command.v "/properties/instrument")
                () );
          ]
         @ Job_attempt.cited
             "The job this resource is made for. Absent when it is made on its \
              uploader's own account."
         @ [
             ( "isDraft",
               Author.schema
                 ~ref_:
                   (Author.ref_at Yield_create_command.v "/properties/isDraft")
                 () );
             ( "cloneToken",
               Author.schema
                 ~ref_:
                   (Author.ref_at Resource_upload.v "/properties/cloneToken")
                 () );
             ( "archiveOriginal",
               Author.schema
                 ~ref_:
                   (Author.ref_at Yield_clone_create_command.v
                      "/properties/archiveOriginal")
                 () );
           ])
       ~required:[ "name"; "file"; "format"; "storageUri" ]
       ~additional_properties:(Boolean_schema false) ())
