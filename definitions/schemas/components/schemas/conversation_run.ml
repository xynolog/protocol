open Xynolog_protocol_schema

let v =
  Author.component "ConversationRun"
    (Author.schema
       ~description:
         "A run of a model over a conversation, as the conversation's log \
          recorded it: what it was given, and how it stands. Its calls are in \
          ConversationRunDetail."
       ~type_:[ Object ]
       ~properties:
         [
           ("runId", Author.schema ~ref_:(Author.ref Run_id.v) ());
           Run_started_payload.answers;
           Run_started_payload.given;
           Run_started_payload.shown_from;
           Run_started_payload.calls_shown_from;
           ( "by",
             Author.schema ~ref_:(Author.ref Agent.v)
               ~description:"Who started the run: the event's `userId`." () );
           Instrument.member
             "What they ran, by their own account: the model and its settings, \
              and the application. Absent when they said nothing.";
           ( "started",
             Author.schema ~description:"When the run's start was recorded."
               ~type_:[ String ] ~format:Date_time () );
           ( "state",
             Author.schema ~ref_:(Author.ref Conversation_run_state.v) () );
           ( "ended",
             Author.schema
               ~description:
                 "When what ended the run was recorded: its turn, or its end. \
                  Absent while it is open."
               ~type_:[ String ] ~format:Date_time () );
           Run_ended_payload.reason;
         ]
       ~required:
         [
           "runId";
           "answersTurnId";
           "given";
           "shownFromTurnId";
           "by";
           "started";
           "state";
         ]
       ~additional_properties:(Boolean_schema false) ())
