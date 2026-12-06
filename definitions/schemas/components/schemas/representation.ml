open Xynolog_protocol_schema

let v =
  Author.component "Representation"
    (Author.schema
       ~description:
         "A specific, byte-addressable rendition of a resource \
          (file/asset/variant)."
       ~type_:[ Object ]
       ~properties:
         [
           ( "@id",
             Author.schema ~description:"Stable ID for this representation."
               ~type_:[ String ] ~format:Uri () );
           ( "@type",
             Author.schema
               ~ref_:(Author.ref One_or_more_strings.v)
               ~description:"Type(s), e.g., schema:MediaObject." () );
           ( "mediaType",
             Author.schema
               ~description:"MIME/media type (e.g., text/markdown, image/png)."
               ~type_:[ String ] () );
           ( "storageUri",
             Author.schema
               ~description:
                 "Working-tree URI identifying where this rendition's bytes \
                  live. Only file:// is supported (e.g. \
                  file://docs/overview.md). The single home of the storage \
                  location: maintained across moves (yield:moved relocates \
                  it), absent when the resource has no stored bytes."
               ~type_:[ String ] () );
           ("filename", Author.schema ~type_:[ String ] ());
           ( "byteSize",
             Author.schema ~description:"Size of the payload in bytes."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "checksum",
             Author.schema
               ~description:
                 "The SHA-256 of the bytes, as 64 lower-case hexadecimal \
                  digits with nothing before them. Whatever compares the \
                  checksums of two representations compares this text."
               ~type_:[ String ] () );
           ( "encoding",
             Author.schema
               ~description:"Compression/transfer encoding if applicable."
               ~type_:[ String ] () );
           ( "language",
             Author.schema
               ~description:"IETF BCP 47 language tag (e.g., en, es-ES)."
               ~type_:[ String ] () );
           ( "width",
             Author.schema ~description:"Pixels (images/video)."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "height",
             Author.schema ~description:"Pixels (images/video)."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "duration",
             Author.schema ~description:"Seconds (audio/video)."
               ~type_:[ Number ] ~minimum:0. () );
           ("created", Author.schema ~type_:[ String ] ~format:Date_time ());
           ("modified", Author.schema ~type_:[ String ] ~format:Date_time ());
           ( "conformsTo",
             Author.schema
               ~ref_:(Author.ref One_or_more_uris.v)
               ~description:
                 "Profile/shape the bytes conform to (e.g., a JSON profile or \
                  SVG profile)."
               () );
           ( "tags",
             Author.schema ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
           ( "rel",
             Author.schema
               ~description:
                 "Semantics of this rendition relative to the resource (e.g., \
                  original, thumbnail, preview, derived)."
               ~type_:[ String ]
               ~enum:
                 [
                   String_literal "original";
                   String_literal "thumbnail";
                   String_literal "preview";
                   String_literal "optimized";
                   String_literal "derived";
                   String_literal "other";
                 ]
               () );
         ]
       ~required:[ "mediaType" ] ~additional_properties:(Boolean_schema true) ())
