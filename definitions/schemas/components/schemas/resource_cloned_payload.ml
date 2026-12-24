open Xynolog_protocol_schema

let v =
  Author.component "ResourceClonedPayload"
    (Author.schema ~description:"Payload for yield:cloned domain event"
       ~type_:[ Object ]
       ~properties:
         [
           ("name", Author.schema ~type_:[ String ] ());
           ("format", Author.schema ~ref_:(Author.ref Content_format.v) ());
           ("contentChecksum", Author.schema ~type_:[ String ] ());
           ( "contentByteSize",
             Author.schema ~type_:[ Integer ] ~minimum:0.
               ~maximum:9007199254740991. () );
           ( "storageUri",
             Author.schema
               ~description:
                 "Where the clone's bytes are, on the resource's display \
                  Representation — the same single home `yield:created` writes \
                  to."
               ~type_:[ String ] () );
           ( "parentResourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v) () );
           ( "entityTypes",
             Author.schema ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
           ("language", Author.schema ~type_:[ String ] ());
           ( "generator",
             Author.schema ~ref_:(Author.ref Agent.v)
               ~description:
                 "Who made the clone: its verified emitter, a person or \
                  software alike. Set by the knowledge base at write time, \
                  never sent by the emitter."
               () );
           ( "creator",
             Author.schema ~ref_:(Author.ref Agent.v)
               ~description:
                 "Who asked for the clone. A clone fulfils no job, so this is \
                  its emitter, as `generator` is. Set by the knowledge base at \
                  write time, never sent by the emitter."
               () );
           ( "wasAttributedTo",
             Author.schema
               ~ref_:(Author.ref One_or_more_agents.v)
               ~description:
                 "PROV-O wasAttributedTo, derived at write time: the cloner \
                  alone. The value the resource view carries."
               () );
         ]
       ~required:
         [
           "name";
           "format";
           "contentChecksum";
           "parentResourceId";
           "generator";
           "creator";
           "wasAttributedTo";
         ]
       ())
