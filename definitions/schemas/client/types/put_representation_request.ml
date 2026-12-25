open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "PutRepresentationRequest"
    (Author.schema ~title:"PutRepresentationRequest"
       ~description:
         "What uploading one more file of a resource is handed: its bytes, and \
          what the upload states of them. RepresentationUpload is the \
          multipart body the content transport sends of it."
       ~type_:[ Object ]
       ~properties:
         (( "file",
            Author.schema ~ref_:(Author.ref Byte_source.v)
              ~description:"The bytes, opened for each sending of the upload."
              () )
         :: List.map
              (fun (name, field) ->
                ( name,
                  match (name, (field : Schema.t)) with
                  (* As a caller holds it: the form's is its text. *)
                  | "instrument", _ ->
                      Author.schema
                        ~ref_:
                          (Author.ref_at Representation.v
                             "/properties/instrument")
                        ()
                  | _, Schema { ref_ = Some _; _ } -> field
                  | _ ->
                      Author.schema
                        ~ref_:
                          (Author.ref_at Representation_fields.v
                             ("/properties/" ^ name))
                        () ))
              Representation_fields.properties)
       ~required:("file" :: Representation_fields.required)
       ~additional_properties:(Boolean_schema false) ())
