open Xynolog_protocol_schema

(* What became of a call, wherever it is said. *)
let outcome =
  ("outcome", Author.schema ~ref_:(Author.ref Tool_call_outcome.v) ())

let told =
  ( "told",
    Author.schema
      ~description:
        "What the model was told of it, word for word: the tool's result, its \
         failure, or that the person declined."
      ~type_:[ String ] () )

let v =
  Author.component "ToolReturnedPayload"
    (Author.schema
       ~description:
         "Payload for conversation:tool-returned domain event: what became of \
          one tool call, and what the model was told."
       ~type_:[ Object ]
       ~properties:
         [
           ( "conversationId",
             Author.schema ~ref_:(Author.ref Conversation_id.v) () );
           ("runId", Author.schema ~ref_:(Author.ref Run_id.v) ());
           ("callId", Author.schema ~ref_:(Author.ref Call_id.v) ());
           outcome;
           told;
         ]
       ~required:[ "conversationId"; "runId"; "callId"; "outcome"; "told" ]
       ())
