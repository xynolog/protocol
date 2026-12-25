open Xynolog_protocol_schema

let v =
  Author.component "ConversationRunDetail"
    (Author.schema
       ~description:
         "A run of a model over a conversation, with each tool it called."
       ~type_:[ Object ]
       ~properties:
         [
           ( "conversationId",
             Author.schema ~ref_:(Author.ref Conversation_id.v) () );
           ("run", Author.schema ~ref_:(Author.ref Conversation_run.v) ());
           ( "steps",
             Author.schema
               ~description:"Each time the model called tools, in order."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Tool_calls_made.v) ())
               () );
         ]
       ~required:[ "conversationId"; "run"; "steps" ]
       ~additional_properties:(Boolean_schema false) ())
