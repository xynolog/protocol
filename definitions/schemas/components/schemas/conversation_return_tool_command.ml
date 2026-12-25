open Xynolog_protocol_schema

let v =
  Author.component "ConversationReturnToolCommand"
    (Author.schema
       ~description:
         "Bus command to record what became of one tool call, and what the \
          model is told of it."
       ~type_:[ Object ]
       ~properties:
         [
           ( "conversationId",
             Author.schema ~ref_:(Author.ref Conversation_id.v) () );
           ("runId", Author.schema ~ref_:(Author.ref Run_id.v) ());
           ("callId", Author.schema ~ref_:(Author.ref Call_id.v) ());
           Tool_returned_payload.outcome;
           Tool_returned_payload.told;
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Authenticated user's DID, injected by the /bus/emit gateway. \
                  Clients do not set this."
               () );
           Instrument.on_command;
         ]
       ~required:[ "conversationId"; "runId"; "callId"; "outcome"; "told" ]
       ())
