open Xynolog_protocol_schema

(* The name a conversation is given. *)
let name =
  ( "name",
    Author.schema ~description:"What the conversation is called."
      ~type_:[ String ] ~min_length:1 () )

let v =
  Author.component "ConversationNamedPayload"
    (Author.schema
       ~description:
         "Payload for mark:conversation-named domain event: a conversation was \
          given a name, in place of any it had."
       ~type_:[ Object ]
       ~properties:
         [
           ( "conversationId",
             Author.schema ~ref_:(Author.ref Conversation_id.v) () );
           name;
         ]
       ~required:[ "conversationId"; "name" ]
       ())
