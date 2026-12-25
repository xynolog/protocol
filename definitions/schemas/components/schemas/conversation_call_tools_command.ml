open Xynolog_protocol_schema

let v =
  Author.component "ConversationCallToolsCommand"
    (Author.schema
       ~description:
         "Bus command to record the tool calls a model made at once. It is \
          sent before any of them is run, and a call whose recording is \
          refused is not made."
       ~type_:[ Object ]
       ~properties:
         [
           ( "conversationId",
             Author.schema ~ref_:(Author.ref Conversation_id.v) () );
           ("runId", Author.schema ~ref_:(Author.ref Run_id.v) ());
           Tools_called_payload.said;
           Tools_called_payload.calls;
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Authenticated user's DID, injected by the /bus/emit gateway. \
                  Clients do not set this."
               () );
           Instrument.on_command;
         ]
       ~required:[ "conversationId"; "runId"; "calls" ]
       ())
