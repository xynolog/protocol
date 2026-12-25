open Xynolog_protocol_schema

(* What to call a conversation, wherever one is described. *)
let title =
  ( "title",
    Author.schema
      ~description:
        "What to call the conversation: the name it was given, or else the \
         name of its first turn's message."
      ~type_:[ String ] () )

let v =
  Author.component "Conversation"
    (Author.schema
       ~description:
         "A conversation, as its log adds it up: its turns, and the runs of a \
          model over it with how each stands. The words of its messages are \
          their resources', and what a run called is in ConversationRunDetail."
       ~type_:[ Object ]
       ~properties:
         [
           ( "conversationId",
             Author.schema ~ref_:(Author.ref Conversation_id.v) () );
           title;
           ( "name",
             Author.schema
               ~description:
                 "The name it was given last. Absent when it was given none."
               ~type_:[ String ] ~min_length:1 () );
           ( "turns",
             Author.schema
               ~description:
                 "Its turns, in the order they were recorded. Each says which \
                  it comes after, so two that come after one turn are two \
                  branches."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Conversation_turn.v) ())
               ~min_items:1 () );
           ( "runs",
             Author.schema
               ~description:"Its runs, in the order they were started."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Conversation_run.v) ())
               () );
         ]
       ~required:[ "conversationId"; "title"; "turns"; "runs" ]
       ~additional_properties:(Boolean_schema false) ())
