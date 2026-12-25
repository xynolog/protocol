open Xynolog_protocol_schema

let v =
  Author.component "ConversationStartRunCommand"
    (Author.schema
       ~description:
         "Bus command to record that a model is being given a conversation to \
          answer. It is sent before the model is asked."
       ~type_:[ Object ]
       ~properties:
         [
           ( "conversationId",
             Author.schema ~ref_:(Author.ref Conversation_id.v) () );
           ("runId", Author.schema ~ref_:(Author.ref Run_id.v) ());
           Run_started_payload.answers;
           ( "givenResourceIds",
             Author.schema
               ~description:
                 "Each text the model is given beside the conversation, by the \
                  resource that holds it, in the order it is given them: one \
                  that `POST /conversations/given` made. Empty when it is \
                  given none."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Resource_id.v) ())
               ~unique_items:true () );
           Run_started_payload.shown_from;
           Run_started_payload.calls_shown_from;
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Authenticated user's DID, injected by the /bus/emit gateway. \
                  Clients do not set this."
               () );
           Instrument.on_command;
         ]
       ~required:
         [
           "conversationId";
           "runId";
           "answersTurnId";
           "givenResourceIds";
           "shownFromTurnId";
         ]
       ())
