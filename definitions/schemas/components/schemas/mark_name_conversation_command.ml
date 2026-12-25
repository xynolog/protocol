open Xynolog_protocol_schema

let v =
  Author.component "MarkNameConversationCommand"
    (Author.schema
       ~description:
         "Bus command to name a conversation, in place of any name it has."
       ~type_:[ Object ]
       ~properties:
         [
           ( "conversationId",
             Author.schema ~ref_:(Author.ref Conversation_id.v) () );
           Conversation_named_payload.name;
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Authenticated user's DID, injected by the /bus/emit gateway. \
                  Clients do not set this."
               () );
           Instrument.on_command;
         ]
       ~required:[ "conversationId"; "name" ]
       ())
