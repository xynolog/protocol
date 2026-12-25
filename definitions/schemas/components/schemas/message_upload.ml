open Xynolog_protocol_schema

let v =
  Author.component "MessageUpload"
    (Author.schema
       ~description:
         "The multipart upload of a turn with its message. A client sends it \
          to the gateway's `PUT \
          /conversations/{conversationId}/turns/{turnId}`, which forwards it \
          untouched to the Archivist's route of the same path. The Archivist \
          makes the message a resource, chooses where its file goes, and adds \
          the turn. The two ids of the path name the turn, so an upload sent \
          again under them is the same one."
       ~type_:[ Object ]
       ~properties:
         [
           ( "name",
             Author.schema
               ~description:
                 "The message's name, as its resource has it. The first turn's \
                  is the conversation's title until the conversation is named."
               ~type_:[ String ] ~min_length:1 () );
           ( "file",
             Author.schema ~ref_:(Author.ref Binary.v)
               ~description:"The message's bytes, as the part carries them." ()
           );
           ( "format",
             Author.schema
               ~description:"Media type of the message (e.g. text/markdown)"
               ~type_:[ String ] () );
           Turn_added_payload.prior_turn;
           Turn_added_payload.run;
           ( "instrument",
             Author.schema
               ~description:
                 "What the message was written with, when the uploader says: a \
                  JSON-stringified array of Instrument, never empty. The \
                  knowledge base records it on the event that makes the \
                  resource and on the one that adds the turn, as the \
                  uploader's own word."
               ~type_:[ String ] () );
         ]
       ~required:[ "name"; "file"; "format" ]
       ())
