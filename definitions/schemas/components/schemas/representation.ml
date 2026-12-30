open Xynolog_protocol_schema

(* What a representation is for. *)
let roles =
  [
    "display";
    "source";
    "thumbnail";
    "preview";
    "optimized";
    "anchored-text";
    "other";
  ]

let roles_enum = List.map (fun role -> Schema.String_literal role)

(* The SHA-256 of a file's bytes, as a pattern writes it inside another. *)
let checksum = "[0-9a-f]{64}"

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
                  it), absent when the rendition has no stored bytes."
               ~type_:[ String ] () );
           ("filename", Author.schema ~type_:[ String ] ());
           ( "byteSize",
             Author.schema ~description:"Size of the payload in bytes."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "checksum",
             Author.schema
               ~description:
                 "The SHA-256 of the bytes, as the Archivist computes it: 64 \
                  lower-case hexadecimal digits with nothing before them. \
                  Whatever compares the checksums of two representations \
                  compares this text."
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
                 "What this rendition is for. `display`: what a reader shows \
                  and annotations attach to, the resource's content; a \
                  resource has one. `source`: what the display was made from, \
                  in the form it is edited in (a drawing beside its picture, \
                  Markdown beside its PDF). `thumbnail`, `preview`, \
                  `optimized`: the display made smaller or quicker to show. \
                  `anchored-text`: the content's words and where each is. \
                  `other`: none of these. Where a rendition came from is not \
                  said here."
               ~type_:[ String ] ~enum:(roles_enum roles) () );
           ( "contentChecksum",
             Author.schema
               ~description:
                 "The checksum of the content an anchored text was read from, \
                  as its upload states. A resource shows the text of its \
                  display's present bytes alone. An event that adds one may be \
                  of a text read from content the resource had before: where \
                  this is not the display's `checksum`, the text is not what \
                  the display says. No other rendition has it."
               ~type_:[ String ] () );
           ( "generator",
             Author.schema ~ref_:(Author.ref Agent.v)
               ~description:
                 "Who added this rendition to the resource: the verified \
                  sender of the upload, a person or software alike. Never \
                  accepted from an uploader. The display has none: the \
                  resource's `generator` made it. A rendition read from the \
                  graph, as a search's may be, does not carry it."
               () );
           Instrument.member
             "What this rendition was made with, each thing by its name, as \
              the upload or command that gave its bytes states: their own \
              word, which nothing checks. New bytes for a resource's display \
              are a new rendition, so the display carries what they were made \
              with, or nothing where nothing was stated. A rendition read from \
              the graph, as a search's may be, does not carry it.";
         ]
       ~required:[ "mediaType"; "checksum" ]
       ~additional_properties:(Boolean_schema true) ())
