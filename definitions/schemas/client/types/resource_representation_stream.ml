open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "ResourceRepresentationStream"
    (Author.schema ~title:"ResourceRepresentationStream"
       ~description:
         "A resource's bytes as the content transport answers them, read as \
          they arrive, with the media type it answered with."
       ~type_:[ Object ]
       ~properties:
         [
           ( "stream",
             Author.schema ~ref_:(Author.ref Byte_stream.v)
               ~description:"The bytes, in order, as they arrive: read once." ()
           );
           ( "contentType",
             Author.schema
               ~ref_:
                 (Author.ref_at Resource_representation.v
                    "/properties/contentType")
               () );
         ]
       ~required:[ "stream"; "contentType" ]
       ~additional_properties:(Boolean_schema false) ())
