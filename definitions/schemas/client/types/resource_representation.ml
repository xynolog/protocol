open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "ResourceRepresentation"
    (Author.schema ~title:"ResourceRepresentation"
       ~description:
         "A resource's bytes as the content transport answers them, whole, \
          with the media type it answered with."
       ~type_:[ Object ]
       ~properties:
         [
           ( "data",
             Author.schema ~ref_:(Author.ref Binary.v)
               ~description:"The bytes, whole." () );
           ( "contentType",
             Author.schema
               ~description:
                 "The media type the content transport answered with."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:[ "data"; "contentType" ]
       ~additional_properties:(Boolean_schema false) ())
