let v =
  Get_resource_events.reading ~name:"get-conversation-events"
    ~operation_id:"getConversationEvents" ~of_:"a conversation"
    ~id:
      ( "conversationId",
        "The conversation whose stream is read.",
        Definitions_schemas.Conversation_id.v )
    ()
