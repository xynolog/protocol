open Xynolog_protocol_schema

let v =
  Author.component "ResourceCreatedPayload"
    (Author.schema ~description:"Payload for yield:created domain event"
       ~type_:[ Object ]
       ~properties:
         [
           ("name", Author.schema ~type_:[ String ] ());
           ("format", Author.schema ~ref_:(Author.ref Content_format.v) ());
           ( "contentChecksum",
             Author.schema ~description:"SHA-256 of content" ~type_:[ String ]
               () );
           ( "contentByteSize",
             Author.schema ~type_:[ Integer ] ~minimum:0.
               ~maximum:9007199254740991. () );
           ( "entityTypes",
             Author.schema ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
           ( "storageUri",
             Author.schema
               ~description:
                 "The creating instruction's URI, recorded on the event. \
                  Append-only, so this value never changes — the LOCATION the \
                  projection serves is maintained across moves and lives on \
                  the resource's display, relocated by yield:moved. Optional: \
                  a resource may have no bytes. Working-tree URI, only file:// \
                  is supported (e.g. file://docs/overview.md)."
               ~type_:[ String ] () );
           ("language", Author.schema ~type_:[ String ] ());
           ("isDraft", Author.schema ~type_:[ Boolean ] ());
           ( "jobId",
             Author.schema ~ref_:(Author.ref Job_id.v)
               ~description:
                 "The job this resource was made in fulfilment of, when its \
                  create cited one. A write that cites the same job on this \
                  resource, by the one who made it, is attributed to that \
                  job's requester: the `creator` here."
               () );
           ( "generatedFrom",
             Author.schema
               ~description:
                 "What this resource was generated from: the resource, and the \
                  annotation on it when the generation was for one. The \
                  resource's descriptor names the resource as \
                  `wasDerivedFrom`."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "resourceId",
                     Author.schema ~ref_:(Author.ref Resource_id.v) () );
                   ( "annotationId",
                     Author.schema ~ref_:(Author.ref Annotation_id.v) () );
                 ]
               ~required:[ "resourceId" ] () );
           ("generationPrompt", Author.schema ~type_:[ String ] ());
           ( "originatedFrom",
             Author.schema
               ~ref_:(Author.ref Resource_origin.v)
               ~description:
                 "The address this resource came from and how it was learned, \
                  as the create stated them. The resource's descriptor carries \
                  the same. Absent when the create stated none."
               () );
           ( "madeAs",
             Author.schema ~ref_:(Author.ref Made_as.v)
               ~description:
                 "What this resource was made as, when it was made for a \
                  conversation. The Archivist's own word, of an upload that \
                  only it may make one by: no other command or upload carries \
                  it. Absent for any other resource."
               () );
           ( "generator",
             Author.schema ~ref_:(Author.ref Agent.v)
               ~description:
                 "Who made this resource: the verified emitter of the create, \
                  a person or software alike. Set by the knowledge base at \
                  write time, never sent by the emitter."
               () );
           ( "creator",
             Author.schema ~ref_:(Author.ref Agent.v)
               ~description:
                 "Who requested this resource — derived by the knowledge base \
                  at write time, never sent by the emitter. For a resource \
                  created in fulfilment of a job, the requester recorded on \
                  that job's job:assigned; otherwise the emitter itself."
               () );
           ( "wasAttributedTo",
             Author.schema
               ~ref_:(Author.ref One_or_more_agents.v)
               ~description:
                 "PROV-O wasAttributedTo, derived at write time from `creator` \
                  and the executor: both parties when they differ, one when \
                  they are the same. The value the resource view carries; \
                  readers do not re-derive it."
               () );
         ]
       ~required:
         [
           "name";
           "format";
           "contentChecksum";
           "generator";
           "creator";
           "wasAttributedTo";
         ]
       ())
