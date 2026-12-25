open Xynolog_protocol_schema

let v =
  Author.component "ConversationEndRunCommand"
    (Author.schema
       ~description:
         "Bus command to record that a run ended without an answer. An \
          application that starts again sends one for each run it left open."
       ~type_:[ Object ]
       ~properties:
         [
           ( "conversationId",
             Author.schema ~ref_:(Author.ref Conversation_id.v) () );
           ("runId", Author.schema ~ref_:(Author.ref Run_id.v) ());
           Run_ended_payload.outcome;
           Run_ended_payload.reason;
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Authenticated user's DID, injected by the /bus/emit gateway. \
                  Clients do not set this."
               () );
           Instrument.on_command;
         ]
       ~required:[ "conversationId"; "runId"; "outcome" ]
       ())
