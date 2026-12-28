open Xynolog_protocol_schema

let v =
  Author.component "YieldCreateCommand"
    (Author.schema
       ~description:
         "Bus command to create a yielded resource in the knowledge base. Who \
          made it and who asked for it are never sent: the knowledge base \
          derives `generator`, `creator` and `wasAttributedTo` from the \
          verified emitter and the cited job."
       ~type_:[ Object ]
       ~properties:
         ([
            ( "_userId",
              Author.schema ~ref_:(Author.ref User_id.v)
                ~description:
                  "Authenticated user's DID, injected by the /bus/emit \
                   gateway. Clients do not set this."
                () );
            Instrument.on_command;
          ]
         @ Job_attempt.cited
             "The job this resource is made for, of which it is the one \
              resource. The knowledge base takes it from the job's holder \
              alone, and records whoever the job is for as who asked for it. \
              Absent when the sender makes it on their own account."
         @ [
             ("name", Resource_upload.given_name "What the resource is called.");
             ( "storageUri",
               Author.schema
                 ~description:
                   "The caller's instruction for WHERE the bytes are — not a \
                    copy of the stored fact. The stored location lives on the \
                    resource's display (`Representation.storageUri`), which is \
                    its single home; this field is the message that puts it \
                    there. It names a file that is there already and that no \
                    resource holds, by whatever name of the place, though the \
                    file be gone. Working-tree URI, only file:// is supported \
                    (e.g. file://docs/overview.md)."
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
           ])
       ~required:
         [ "name"; "storageUri"; "contentChecksum"; "byteSize"; "format" ]
       ())
