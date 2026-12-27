open Xynolog_protocol_schema

let role = "anchored-text"

(* What an upload states of any file it adds. *)
let as_any_file name = (name, List.assoc name Representation_fields.properties)

(* What the result of a job for an anchored text says beside what became of it. *)
let read_by_a_job =
  ( "contentChecksum",
    Author.schema
      ~description:
        "The content this is about, on a job that was to add a resource's \
         anchored text: the checksum of the bytes the job read, or, where it \
         read none, of the display's by the record. Absent where the record \
         has none to name, since the resource has no display or its file holds \
         bytes the record does not say it has; and on any other job."
      ~type_:[ String ]
      ~pattern:("^" ^ Representation.checksum ^ "$")
      () )

let v =
  Author.component "AnchoredTextFields"
    (Author.schema
       ~description:
         "What an upload states of an anchored text it adds to a resource. It \
          names no place: the Archivist chooses it. The text belongs to the \
          content it was read from, which has at most one, so the one added \
          takes the place of that content's. The resource shows the one of its \
          display's present bytes."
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
                 "The checksum of the bytes this text was read from: the \
                  display's, or those of a content it had before, as when it \
                  was given new content while the text was read. The upload is \
                  refused where the display never had them."
               ~type_:[ String ]
               ~pattern:("^" ^ Representation.checksum ^ "$")
               () );
           ( "replaces",
             Author.schema
               ~description:
                 "The checksum of the anchored text this one takes the place \
                  of, which is the one read from the same bytes. Absent where \
                  there is none. The upload is refused where those bytes have \
                  another by now."
               ~type_:[ String ]
               ~pattern:("^" ^ Representation.checksum ^ "$")
               () );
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
