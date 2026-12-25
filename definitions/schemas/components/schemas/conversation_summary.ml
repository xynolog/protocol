open Xynolog_protocol_schema

let v =
  Author.component "ConversationSummary"
    (Author.schema ~description:"A conversation, as a list of them shows it."
       ~type_:[ Object ]
       ~properties:
         [
           ( "conversationId",
             Author.schema ~ref_:(Author.ref Conversation_id.v) () );
           Conversation.title;
           ( "began",
             Author.schema ~description:"When its first turn was recorded."
               ~type_:[ String ] ~format:Date_time () );
           ( "lastAddedTo",
             Author.schema
               ~description:
                 "When its latest turn was recorded. Neither a run nor a new \
                  name moves it."
               ~type_:[ String ] ~format:Date_time () );
           ( "writers",
             Author.schema
               ~description:
                 "Who has written in it: whoever added a turn, each once, in \
                  the order of their first."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Agent.v) ())
               ~min_items:1 () );
         ]
       ~required:
         [ "conversationId"; "title"; "began"; "lastAddedTo"; "writers" ]
       ~additional_properties:(Boolean_schema false) ())
