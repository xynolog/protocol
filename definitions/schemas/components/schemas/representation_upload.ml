open Xynolog_protocol_schema

let v =
  Author.component "RepresentationUpload"
    (Author.schema
       ~description:
         "The multipart upload that adds a representation to a resource: the \
          file, and its RepresentationFields, or its AnchoredTextFields where \
          its `rel` is `anchored-text`. A client sends it to the gateway's \
          `POST /resources/{id}/representations`; the gateway forwards it \
          untouched to the Archivist's, which stores the bytes and records the \
          representation."
       ~all_of:
         [
           Author.schema
             ~one_of:
               [
                 Author.schema ~ref_:(Author.ref Representation_fields.v) ();
                 Author.schema ~ref_:(Author.ref Anchored_text_fields.v) ();
               ]
             ~discriminator:
               (Author.discriminator
                  ~mapping:
                    ((Anchored_text_fields.role, Anchored_text_fields.v)
                    :: List.map
                         (fun role -> (role, Representation_fields.v))
                         Added_representation_role.roles)
                  "rel")
             ();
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
