open Xynolog_protocol_schema

let v =
  Author.component "ResourceUpload"
    (Author.schema
       ~description:
         "The multipart upload that creates a resource. A client sends it to \
          the gateway's `POST /resources`; the gateway forwards it untouched \
          to the Archivist's `POST /resources`, which stores the bytes and \
          records the resource. One body, two hops."
       ~type_:[ Object ]
       ~properties:
         [
           ( "name",
             Author.schema ~description:"Human-readable resource name"
               ~type_:[ String ] () );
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
                  one. No part of its path begins with a `.`, unless it is `.` \
                  alone."
               ~type_:[ String ] () );
           ( "language",
             Author.schema ~description:"ISO 639-1 language code"
               ~type_:[ String ] () );
           ( "entityTypes",
             Author.schema
               ~description:"JSON-stringified array of entity type names"
               ~type_:[ String ] () );
           ( "sourceAnnotationId",
             Author.schema
               ~ref_:(Author.ref Annotation_id.v)
               ~description:
                 "For AI-generated resources: the annotation that triggered \
                  generation. Nested into generatedFrom.annotationId on the \
                  persisted event."
               () );
           ( "sourceResourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "For AI-generated resources: the source resource the \
                  generating annotation lives on. Nested into \
                  generatedFrom.resourceId on the persisted event."
               () );
           ( "generationPrompt",
             Author.schema
               ~description:
                 "For AI-generated resources: the prompt that drove generation"
               ~type_:[ String ] () );
           ( "originatedFrom",
             Author.schema
               ~description:
                 "The address the content came from and how it was learned: a \
                  JSON-stringified ResourceOrigin. Absent when the uploader \
                  knows none."
               ~type_:[ String ] () );
           ( "generator",
             Author.schema
               ~description:
                 "For AI-generated resources: JSON-stringified Agent naming \
                  the model/worker that produced the content. Its identity \
                  must be the uploading agent's own — the knowledge base \
                  refuses a generator naming anyone else. `creator` and \
                  `wasAttributedTo` are never sent; the knowledge base derives \
                  them from the cited job."
               ~type_:[ String ] () );
           ( "jobId",
             Author.schema ~ref_:(Author.ref Job_id.v)
               ~description:
                 "The job this resource fulfils, when a worker is creating it. \
                  Forwarded onto yield:create; the knowledge base derives who \
                  requested the resource from the cited job's own events, and \
                  refuses a worker-role create that cites none. Absent for a \
                  person's own upload."
               () );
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
                  `originatedFrom` and the generation fields are then not \
                  read."
               ~type_:[ String ] () );
           ( "archiveOriginal",
             Author.schema
               ~description:
                 "With `cloneToken`: 'true' archives the source once the clone \
                  exists."
               ~type_:[ String ] () );
         ]
       ~required:[ "name"; "file"; "format"; "storageUri" ]
       ())
