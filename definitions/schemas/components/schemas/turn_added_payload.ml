open Xynolog_protocol_schema

(* What a turn says beside its own id and its message, wherever a turn is. *)
let prior_turn =
  ( "priorTurnId",
    Author.schema ~ref_:(Author.ref Turn_id.v)
      ~description:
        "The turn this one comes after. Absent for a turn that comes after \
         none: the conversation's first, or a second beginning of it."
      () )

let run =
  ( "runId",
    Author.schema ~ref_:(Author.ref Run_id.v)
      ~description:
        "The run of a model that made the message. The turn ends it. Absent \
         when no run did."
      () )

let message =
  ( "message",
    Author.schema
      ~ref_:(Author.ref Resource_at_checksum.v)
      ~description:
        "The resource that is the turn's message, and the content it then had."
      () )

let v =
  Author.component "TurnAddedPayload"
    (Author.schema
       ~description:
         "Payload for yield:turn-added domain event: a message joined a \
          conversation."
       ~type_:[ Object ]
       ~properties:
         [
           ( "conversationId",
             Author.schema ~ref_:(Author.ref Conversation_id.v) () );
           ("turnId", Author.schema ~ref_:(Author.ref Turn_id.v) ());
           prior_turn;
           message;
           run;
         ]
       ~required:[ "conversationId"; "turnId"; "message" ]
       ())
