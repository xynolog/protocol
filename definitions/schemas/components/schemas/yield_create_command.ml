open Xynolog_protocol_schema

let v =
  Author.component "YieldCreateCommand"
    (Author.schema
       ~description:
         "Bus command to create a yielded resource in the knowledge base."
       ~type_:[ Object ]
       ~properties:
         [
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Authenticated user's DID, injected by the /bus/emit gateway. \
                  Clients do not set this."
               () );
           ( "_roles",
             Author.schema
               ~description:
                 "The emitter's capabilities (the token's `roles`), injected \
                  by the /bus/emit gateway. Clients do not set this. An \
                  emitter carrying the worker role must cite the job this \
                  resource fulfils in `jobId`; the Stower refuses the create \
                  otherwise."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
           ( "jobId",
             Author.schema ~ref_:(Author.ref Job_id.v)
               ~description:
                 "The job this resource fulfils. Required when the emitter \
                  carries the worker role; absent for self-initiated work (a \
                  person, or an agent acting on its own). The knowledge base \
                  derives who requested this resource from the cited job's own \
                  events — the emitter never says who the work was for."
               () );
           ("name", Author.schema ~type_:[ String ] ());
           ( "storageUri",
             Author.schema
               ~description:
                 "The caller's instruction for WHERE the bytes are — not a \
                  copy of the stored fact. The stored location lives on the \
                  resource's primary Representation \
                  (`Representation.storageUri`), which is its single home; \
                  this field is the message that puts it there. Working-tree \
                  URI, only file:// is supported (e.g. \
                  file://docs/overview.md)."
               ~type_:[ String ] () );
           ("contentChecksum", Author.schema ~type_:[ String ] ());
           ( "byteSize",
             Author.schema ~type_:[ Integer ] ~minimum:0.
               ~maximum:9007199254740991. () );
           ("format", Author.schema ~ref_:(Author.ref Content_format.v) ());
           ("language", Author.schema ~type_:[ String ] ());
           ( "entityTypes",
             Author.schema ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
           ("isDraft", Author.schema ~type_:[ Boolean ] ());
           ( "generatedFrom",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ( "resourceId",
                     Author.schema ~ref_:(Author.ref Resource_id.v) () );
                   ( "annotationId",
                     Author.schema ~ref_:(Author.ref Annotation_id.v) () );
                 ]
               () );
           ("generationPrompt", Author.schema ~type_:[ String ] ());
           ( "originatedFrom",
             Author.schema
               ~ref_:(Author.ref Resource_origin.v)
               ~description:
                 "The address the content came from and how it was learned. \
                  Absent when the emitter knows none."
               () );
           ( "generator",
             Author.schema
               ~ref_:(Author.ref One_or_more_agents.v)
               ~description:
                 "The Software peer that produced the content, when software \
                  did. Its identity must be the emitter's own — the knowledge \
                  base refuses a generator naming anyone else, and supplies it \
                  from the verified emitter when omitted. `creator` and \
                  `wasAttributedTo` are never sent; the knowledge base derives \
                  them from the emitter and the cited job."
               () );
         ]
       ~required:
         [ "name"; "storageUri"; "contentChecksum"; "byteSize"; "format" ]
       ())
