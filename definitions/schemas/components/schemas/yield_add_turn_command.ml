open Xynolog_protocol_schema

let v =
  Author.component "YieldAddTurnCommand"
    (Author.schema
       ~description:
         "Bus command to add a turn whose message is a resource the knowledge \
          base already holds. A message that is not there yet is uploaded with \
          its turn, at `PUT /conversations/{conversationId}/turns/{turnId}`."
       ~type_:[ Object ]
       ~properties:
         [
           ( "conversationId",
             Author.schema ~ref_:(Author.ref Conversation_id.v) () );
           ("turnId", Author.schema ~ref_:(Author.ref Turn_id.v) ());
           Turn_added_payload.prior_turn;
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:"The resource that is the turn's message." () );
           Turn_added_payload.run;
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Authenticated user's DID, injected by the /bus/emit gateway. \
                  Clients do not set this."
               () );
           Instrument.on_command;
         ]
       ~required:[ "conversationId"; "turnId"; "resourceId" ]
       ())
