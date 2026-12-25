open Xynolog_protocol_schema

(* How a run ended, wherever it is said. *)
let outcome = ("outcome", Author.schema ~ref_:(Author.ref Run_end.v) ())

let reason =
  ( "reason",
    Author.schema
      ~description:
        "Why, in words: a failure's message, or what cut the run off. Absent \
         when there is nothing to say."
      ~type_:[ String ] ~min_length:1 () )

let v =
  Author.component "RunEndedPayload"
    (Author.schema
       ~description:
         "Payload for conversation:run-ended domain event: a run ended without \
          an answer."
       ~type_:[ Object ]
       ~properties:
         [
           ( "conversationId",
             Author.schema ~ref_:(Author.ref Conversation_id.v) () );
           ("runId", Author.schema ~ref_:(Author.ref Run_id.v) ());
           outcome;
           reason;
         ]
       ~required:[ "conversationId"; "runId"; "outcome" ]
       ())
