open Xynolog_protocol_schema

let v =
  Author.component "AnchoredTextUpload"
    (Author.schema
       ~description:
         "The multipart upload that adds an anchored text to a resource: the \
          file, and its AnchoredTextFields. It is sent and forwarded as a \
          RepresentationUpload is, and by the same routes."
       ~all_of:
         [
           Author.schema ~ref_:(Author.ref Anchored_text_fields.v) ();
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

(* The body of the routes that add a file to a resource, which its [rel] tells
   to be one or the other. *)
let or_representation_upload =
  Author.schema
    ~one_of:
      [
        Author.schema ~ref_:(Author.ref Representation_upload.v) ();
        Author.schema ~ref_:(Author.ref v) ();
      ]
    ~discriminator:
      (Author.discriminator
         ~mapping:
           (List.map
              (fun role -> (role, Representation_upload.v))
              Added_representation_role.roles
           @ [ (Anchored_text_fields.role, v) ])
         "rel")
    ()
