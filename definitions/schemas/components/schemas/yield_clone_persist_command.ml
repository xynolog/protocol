open Xynolog_protocol_schema

let v =
  Author.component "YieldClonePersistCommand"
    (Author.schema
       ~description:
         "Command: take a clone's file, which is in the working tree already, \
          into the record and append `yield:cloned`.\n\n\
          The INNER half of the clone flow. `yield:clone-create` reaches the \
          CloneTokenManager, which alone can validate the token and read the \
          source's entity types; it then emits this so the Stower — the only \
          appendEvent caller — writes the domain event.\n\n\
          Distinct from `yield:create` because a clone is a distinct \
          operation, not a creation with an extra field. It REQUIRES a parent, \
          and that requirement is what a separate command expresses: an \
          optional `parentResourceId` on the create command could not say that \
          a clone without a parent is not a clone. `ResourceClonedPayload` \
          requires it for the same reason.\n\n\
          Generated resources are NOT clones: they carry provenance in \
          `generatedFrom` and stay on `yield:create`."
       ~type_:[ Object ]
       ~properties:
         [
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Injected by the gateway from the authenticated principal; \
                  never supplied by a wire caller."
               () );
           Instrument.on_command;
           ("name", Resource_upload.given_name "What the copy is called.");
           ( "storageUri",
             Author.schema
               ~description:
                 "The caller's instruction for WHERE the bytes are: a file \
                  that is there already and that no resource holds, by \
                  whatever name of the place, though the file be gone. The \
                  stored location lives on the clone's display, the one home \
                  of a storage URI."
               ~type_:[ String ] () );
           ("contentChecksum", Author.schema ~type_:[ String ] ());
           ( "byteSize",
             Author.schema ~type_:[ Integer ] ~minimum:0.
               ~maximum:9007199254740991. () );
           ("format", Author.schema ~ref_:(Author.ref Content_format.v) ());
           ("language", Author.schema ~type_:[ String ] ());
           ( "entityTypes",
             Author.schema
               ~description:
                 "Inherited from the source resource by the CloneTokenManager, \
                  which is the only party that knows the token is valid."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
           ( "parentResourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "The resource this one is cloned FROM. Required: it is what \
                  makes this a clone rather than a creation."
               () );
         ]
       ~required:
         [
           "name";
           "storageUri";
           "contentChecksum";
           "byteSize";
           "format";
           "parentResourceId";
         ]
       ())
