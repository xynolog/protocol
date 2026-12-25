open Xynolog_protocol_schema

(* Which turn a run answers, and from which on it was shown them, wherever a run is. *)
let answers =
  ( "answersTurnId",
    Author.schema ~ref_:(Author.ref Turn_id.v)
      ~description:"The turn the run answers." () )

let shown_from =
  ( "shownFromTurnId",
    Author.schema ~ref_:(Author.ref Turn_id.v)
      ~description:
        "The oldest turn whose message the model was shown: a turn on the way \
         back from the one it answers, or that one."
      () )

let calls_shown_from =
  ( "callsShownFromTurnId",
    Author.schema ~ref_:(Author.ref Turn_id.v)
      ~description:
        "The oldest turn from which on the model was also shown the tool calls \
         and results of the runs that made the messages it was shown. Absent \
         when it was shown none."
      () )

let given =
  ( "given",
    Author.schema
      ~description:
        "Each text the model was given beside the conversation, its \
         instructions and its tool definitions, in the order it was given \
         them. Empty when it was given none."
      ~type_:[ Array ]
      ~items:(Author.schema ~ref_:(Author.ref Resource_at_checksum.v) ())
      () )

let v =
  Author.component "RunStartedPayload"
    (Author.schema
       ~description:
         "Payload for conversation:run-started domain event: a model was given \
          a conversation to answer. With the texts it was given, the turns \
          from the oldest it was shown to the one it answers, and the calls \
          and results of their runs, what it read can be put together again."
       ~type_:[ Object ]
       ~properties:
         [
           ( "conversationId",
             Author.schema ~ref_:(Author.ref Conversation_id.v) () );
           ("runId", Author.schema ~ref_:(Author.ref Run_id.v) ());
           answers;
           given;
           shown_from;
           calls_shown_from;
         ]
       ~required:
         [
           "conversationId";
           "runId";
           "answersTurnId";
           "given";
           "shownFromTurnId";
         ]
       ())
