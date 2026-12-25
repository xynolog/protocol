open Xynolog_protocol_schema

let of_upload name =
  ( name,
    Author.schema
      ~ref_:(Author.ref_at Message_upload.v ("/properties/" ^ name))
      () )

let v =
  Author.schema_file "client/types" "PutMessageRequest"
    (Author.schema ~title:"PutMessageRequest"
       ~description:
         "What uploading a turn with its message is handed beside the \
          conversation's id and the turn's: the message's bytes, and what the \
          upload states of them and of the turn. Each member is as a caller \
          holds it; MessageUpload is the multipart body the content transport \
          sends of it."
       ~type_:[ Object ]
       ~properties:
         [
           of_upload "name";
           ( "file",
             Author.schema ~ref_:(Author.ref Byte_source.v)
               ~description:
                 "The message's bytes, opened for each sending of the upload: \
                  the multipart body's `file` part each time."
               () );
           of_upload "format";
           Turn_added_payload.prior_turn;
           Turn_added_payload.run;
           ( "instrument",
             Author.schema
               ~ref_:
                 (Author.ref_at Yield_add_turn_command.v
                    "/properties/instrument")
               () );
         ]
       ~required:[ "name"; "file"; "format" ]
       ~additional_properties:(Boolean_schema false) ())
