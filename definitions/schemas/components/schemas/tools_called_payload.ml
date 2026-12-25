open Xynolog_protocol_schema

(* What a model said and called at once, wherever it is said. *)
let said =
  ( "said",
    Author.schema
      ~description:
        "What the model said beside its calls, in its own words. Absent when \
         it said nothing."
      ~type_:[ String ] ~min_length:1 () )

let calls =
  ( "calls",
    Author.schema ~description:"Each call, in the order the model made them."
      ~type_:[ Array ]
      ~items:(Author.schema ~ref_:(Author.ref Tool_call.v) ())
      ~min_items:1 () )

let v =
  Author.component "ToolsCalledPayload"
    (Author.schema
       ~description:
         "Payload for conversation:tools-called domain event: a model called \
          tools, all at once. It is recorded before any of them is run."
       ~type_:[ Object ]
       ~properties:
         [
           ( "conversationId",
             Author.schema ~ref_:(Author.ref Conversation_id.v) () );
           ("runId", Author.schema ~ref_:(Author.ref Run_id.v) ());
           said;
           calls;
         ]
       ~required:[ "conversationId"; "runId"; "calls" ]
       ())
