open Xynolog_protocol_schema

let properties =
  [
    ( "format",
      Author.schema
        ~description:
          "Media type of the file (e.g. application/pdf, image/png): one the \
           media-type registry has."
        ~type_:[ String ] () );
    ("rel", Author.schema ~ref_:(Author.ref Added_representation_role.v) ());
    ( "storageUri",
      Author.schema
        ~description:
          "Where the file goes in the working tree (file://...). No part of \
           its path begins with a `.`, unless it is `.` alone. No other file \
           is there, and no resource holds one there, by whatever name of the \
           place, though the file be gone."
        ~type_:[ String ] () );
    ( "language",
      Author.schema ~description:"IETF BCP 47 language tag (e.g., en, es-ES)."
        ~type_:[ String ] () );
    ( "instrument",
      Author.schema
        ~description:
          "What this file was made with, when the uploader says: a \
           JSON-stringified array of Instrument, never empty. The knowledge \
           base records it on the event that adds the file, as the uploader's \
           own word, and the representation shows it. The display, and each \
           other file, says its own."
        ~type_:[ String ] () );
  ]

let required = [ "format"; "rel"; "storageUri" ]

let v =
  Author.component "RepresentationFields"
    (Author.schema
       ~description:
         "What an upload states of a file it adds to a resource beside its \
          display."
       ~type_:[ Object ] ~properties ~required ())
