open Xynolog_protocol_schema

let v =
  Author.component "ResourceAtChecksum"
    (Author.schema
       ~description:
         "A resource, and the content it had when it was pointed to: the \
          checksum of its display, as the Archivist read it from its record."
       ~type_:[ Object ]
       ~properties:
         [
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
           ( "contentChecksum",
             Author.schema ~description:"SHA-256 of the content"
               ~type_:[ String ] () );
         ]
       ~required:[ "resourceId"; "contentChecksum" ]
       ~additional_properties:(Boolean_schema false) ())
