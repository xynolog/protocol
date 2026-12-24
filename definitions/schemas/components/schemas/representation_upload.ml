open Xynolog_protocol_schema

let v =
  Author.component "RepresentationUpload"
    (Author.schema
       ~description:
         "The multipart upload that adds a representation to a resource: the \
          file, and its RepresentationFields. A client sends it to the \
          gateway's `POST /resources/{id}/representations`; the gateway \
          forwards it untouched to the Archivist's, which stores the bytes and \
          records the representation."
       ~all_of:
         [
           Author.schema ~ref_:(Author.ref Representation_fields.v) ();
           Author.schema ~type_:[ Object ]
             ~properties:
               [
                 ( "file",
                   Author.schema ~ref_:(Author.ref Binary.v)
                     ~description:"The bytes, as the part carries them." () );
               ]
             ~required:[ "file" ] ();
         ]
       ())
