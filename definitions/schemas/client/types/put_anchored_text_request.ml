open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "PutAnchoredTextRequest"
    (Author.schema ~title:"PutAnchoredTextRequest"
       ~description:
         "What uploading a resource's anchored text is handed: its bytes, a \
          PageAnchoredText, and what the upload states of them. The transport \
          states the rest of AnchoredTextFields, which is the same for every \
          one: its `format` and its `rel`. RepresentationUpload is the \
          multipart body the content transport sends of it."
       ~type_:[ Object ]
       ~properties:
         (( "file",
            Author.schema ~ref_:(Author.ref Byte_source.v)
              ~description:"The bytes, opened for each sending of the upload."
              () )
          :: ( "instrument",
               Author.schema
                 ~ref_:(Author.ref_at Representation.v "/properties/instrument")
                 () )
          :: Job_attempt.cited
               "The job this text is made for: one that yields it, or the one \
                that made the resource. Absent when it is added on its \
                uploader's own account."
         @ List.map
             (fun name ->
               ( name,
                 Author.schema
                   ~ref_:
                     (Author.ref_at Anchored_text_fields.v
                        ("/properties/" ^ name))
                   () ))
             [ "contentChecksum"; "replaces"; "language" ])
       ~required:[ "file"; "contentChecksum" ]
       ~additional_properties:(Boolean_schema false) ())
