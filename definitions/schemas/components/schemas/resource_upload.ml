open Xynolog_protocol_schema

(* A name somebody gives a resource, wherever they give it one: here, in a
   command, and as the title of what a job is to make. A gather leaves out a
   resource whose name is empty (contract/LIBRARIAN.md), so nobody gives it that.
   What says how a resource is recorded states no length: whatever is recorded
   is read. *)
let given_name description =
  let most = 1024 in
  Author.schema
    ~description:
      (Printf.sprintf "%s Not empty, and at most %d code points." description
         most)
    ~type_:[ String ] ~min_length:1 ~max_length:most ()

let v =
  Author.component "ResourceUpload"
    (Author.schema
       ~description:
         "The multipart upload that creates a resource. A client sends it to \
          the gateway's `POST /resources`; the gateway forwards it untouched \
          to the Archivist's `POST /resources`, which stores the bytes and \
          records the resource. One body, two hops. Who made the resource and \
          who asked for it are never sent: the knowledge base derives \
          `generator`, `creator` and `wasAttributedTo` from the verified \
          uploader and the cited job."
       ~type_:[ Object ]
       ~properties:
         ([
            ( "name",
              given_name "What the resource is called, for people to read." );
            ( "file",
              Author.schema ~ref_:(Author.ref Binary.v)
                ~description:
                  "The bytes, as the part carries them: the resource's display."
                () );
            ( "representation",
              Author.schema
                ~description:
                  "Further files of the resource, a part each: its \
                   representations beside the display. Each is stored and \
                   recorded as `POST /resources/{id}/representations` does."
                ~type_:[ Array ]
                ~items:(Author.schema ~ref_:(Author.ref Binary.v) ())
                () );
            ( "representationFields",
              Author.schema
                ~description:
                  "What the `representation` parts are: a JSON-stringified \
                   array of RepresentationFields, one for each part, in the \
                   parts' order. Absent when there is none."
                ~type_:[ String ] () );
            ( "format",
              Author.schema
                ~description:
                  "Media type of the content (e.g. text/plain, text/markdown, \
                   image/png)"
                ~type_:[ String ] () );
            ( "storageUri",
              Author.schema
                ~description:
                  "Where the content lives (file://... for local). Required — \
                   the client names the location; the server does not derive \
                   one. No part of its path begins with a `.`, unless it is \
                   `.` alone. No other file is there, and no resource holds \
                   one there, by whatever name of the place, though the file \
                   be gone."
                ~type_:[ String ] () );
            ( "language",
              Author.schema
                ~description:"IETF BCP 47 language tag (e.g., en, es-ES)."
                ~type_:[ String ] () );
            ( "entityTypes",
              Author.schema
                ~description:"JSON-stringified array of entity type names"
                ~type_:[ String ] () );
            ( "sourceAnnotationId",
              Author.schema
                ~ref_:(Author.ref Annotation_id.v)
                ~description:
                  "The annotation the content was made for, when it was made \
                   for one. Nested into generatedFrom.annotationId on the \
                   persisted event."
                () );
            ( "sourceResourceId",
              Author.schema ~ref_:(Author.ref Resource_id.v)
                ~description:
                  "The resource the content was made from, which that \
                   annotation is on. Nested into generatedFrom.resourceId on \
                   the persisted event."
                () );
            ( "generationPrompt",
              Author.schema
                ~description:
                  "What whoever made the content was asked for, in the words \
                   they were asked in."
                ~type_:[ String ] () );
            ( "originatedFrom",
              Author.schema
                ~description:
                  "The address the content came from and how it was learned: a \
                   JSON-stringified ResourceOrigin. Absent when the uploader \
                   knows none."
                ~type_:[ String ] () );
            ( "instrument",
              Author.schema
                ~description:
                  "What the content was made with, when the uploader says: a \
                   JSON-stringified array of Instrument, never empty. The \
                   knowledge base records it on the event that creates the \
                   resource, as the uploader's own word. Each file of \
                   `representation` states its own in `representationFields`."
                ~type_:[ String ] () );
          ]
         @ Job_attempt.cited_in_a_form
             "The job this resource is made for, of which it is the one \
              resource. The knowledge base takes it from the job's holder \
              alone, and records whoever the job is for as who asked for it. \
              Absent when the uploader makes it on their own account."
         @ [
             ( "isDraft",
               Author.schema
                 ~description:
                   "'true' or 'false' — whether the resource is a draft"
                 ~type_:[ String ] () );
             ( "cloneToken",
               Author.schema
                 ~description:
                   "A clone token from `yield:clone-token-requested`. With it, \
                    the resource is created as a clone of the token's source, \
                    inheriting its entity types; `language`, `entityTypes`, \
                    `originatedFrom`, `sourceAnnotationId`, `sourceResourceId` \
                    and `generationPrompt` are then not read. `instrument` is: \
                    it says what the clone was made with."
                 ~type_:[ String ] () );
             ( "archiveOriginal",
               Author.schema
                 ~description:
                   "With `cloneToken`: 'true' archives the source once the \
                    clone exists."
                 ~type_:[ String ] () );
           ])
       ~required:[ "name"; "file"; "format"; "storageUri" ]
       ())
