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
         :: ( "jobId",
              Author.schema ~ref_:(Author.ref Job_id.v)
                ~description:
                  "The job a worker adds it for. Absent for a person's own."
                () )
         :: List.map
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
