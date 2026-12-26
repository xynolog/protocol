open Xynolog_protocol_schema

let role = "anchored-text"

(* What an upload states of any file it adds. *)
let as_any_file name = (name, List.assoc name Representation_fields.properties)

let v =
  Author.component "AnchoredTextFields"
    (Author.schema
       ~description:
         "What an upload states of an anchored text it adds to a resource. It \
          names no place: the Archivist chooses it. A resource has at most \
          one, so the one added takes the place of the one there."
       ~type_:[ Object ]
       ~properties:
         [
           ( "format",
             Author.schema
               ~description:
                 "The media type of an anchored text, which no upload gives a \
                  file of another `rel`. The bytes are a PageAnchoredText."
               ~type_:[ String ]
               ~enum:[ String_literal Page_anchored_text.media_type ]
               () );
           ( "rel",
             Author.schema ~type_:[ String ] ~enum:[ String_literal role ] () );
           ( "contentChecksum",
             Author.schema
               ~description:
                 "The checksum of the bytes this text was read from. The \
                  upload is refused where they are not the display's, whose \
                  content then changed while it was read."
               ~type_:[ String ] ~pattern:"^[0-9a-f]{64}$" () );
           ( "replaces",
             Author.schema
               ~description:
                 "The checksum of the anchored text this one takes the place \
                  of, which is the one the resource has. Absent where it has \
                  none. The upload is refused where the resource has another \
                  by now."
               ~type_:[ String ] ~pattern:"^[0-9a-f]{64}$" () );
           ( "jobId",
             Author.schema ~ref_:(Author.ref Job_id.v)
               ~description:
                 "The job this text is added for: one that yields it, or the \
                  one that made the resource. The knowledge base records it, \
                  holds the upload to that job, and refuses a worker-role \
                  upload that cites none. Absent for a person's own."
               () );
           as_any_file "language";
           as_any_file "instrument";
         ]
       ~required:[ "format"; "rel"; "contentChecksum" ]
       ~not_:(Author.schema ~required:[ "storageUri" ] ())
       ())
