open Xynolog_protocol_schema

let v =
  Author.component "ConversationReference"
    (Author.schema
       ~description:
         "A conversation that refers to a resource: the resource is the \
          message of one of its turns, or a text a model was given in it. It \
          is one entry, however many of its turns and runs refer to the \
          resource."
       ~type_:[ Object ]
       ~properties:
         [
           ( "kind",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "conversation" ]
               () );
           ( "conversationId",
             Author.schema ~ref_:(Author.ref Conversation_id.v) () );
           ( "title",
             Author.schema
               ~description:
                 "What to call the conversation, as Conversation's `title` is. \
                  Absent where the Archivist did not say."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:[ "kind"; "conversationId" ]
       ())
