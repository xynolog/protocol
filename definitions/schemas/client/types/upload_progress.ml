open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "UploadProgress"
    (Author.schema ~title:"UploadProgress"
       ~description:
         "What an upload reports as it goes, told apart by `phase`: that it \
          began, with its size when its ByteSource states one, then the bytes \
          sent so far, then the resource they are of. An upload of several \
          files reports them as one: its size is all of theirs, stated when \
          every ByteSource states its own. An upload with a source that states \
          no length reports none: a size it made up would be a size the caller \
          could not tell from a true one."
       ~one_of:
         [
           Author.schema ~description:"The upload began." ~type_:[ Object ]
             ~properties:
               [
                 ( "phase",
                   Author.schema ~type_:[ String ]
                     ~enum:[ String_literal "started" ]
                     () );
                 ( "totalBytes",
                   Author.schema
                     ~description:
                       "How many bytes the upload is: the length of its \
                        ByteSource, or of all of them together. Absent when \
                        one states none."
                     ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991.
                     () );
               ]
             ~required:[ "phase" ] ~additional_properties:(Boolean_schema false)
             ();
           Author.schema ~description:"Bytes were sent." ~type_:[ Object ]
             ~properties:
               [
                 ( "phase",
                   Author.schema ~type_:[ String ]
                     ~enum:[ String_literal "progress" ]
                     () );
                 ( "bytesUploaded",
                   Author.schema ~description:"How many bytes are sent so far."
                     ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991.
                     () );
                 ( "totalBytes",
                   Author.schema
                     ~description:
                       "How many bytes the upload is: the length of its \
                        ByteSource, or of all of them together. Absent when \
                        one states none."
                     ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991.
                     () );
               ]
             ~required:[ "phase"; "bytesUploaded" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema
             ~description:
               "The upload ended: the resource it made, or added a \
                representation to."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "phase",
                   Author.schema ~type_:[ String ]
                     ~enum:[ String_literal "finished" ]
                     () );
                 ( "resourceId",
                   Author.schema ~ref_:(Author.ref Resource_id.v) () );
               ]
             ~required:[ "phase"; "resourceId" ]
             ~additional_properties:(Boolean_schema false) ();
         ]
       ~discriminator:(Author.discriminator "phase")
       ())
