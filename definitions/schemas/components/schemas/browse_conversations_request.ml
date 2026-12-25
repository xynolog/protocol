open Xynolog_protocol_schema

let v =
  Author.component "BrowseConversationsRequest"
    (Author.schema
       ~description:
         "Request for a page of the knowledge base's conversations, the one \
          with the latest turn first."
       ~type_:[ Object ]
       ~properties:
         [
           ( "conversationIds",
             Author.schema
               ~description:
                 "Which conversations to list. Absent for all of them. One the \
                  knowledge base does not hold is left out."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Conversation_id.v) ())
               ~min_items:1 ~max_items:200 ~unique_items:true () );
           ( "offset",
             Author.schema
               ~description:
                 "How many of the conversations are passed over before the \
                  page begins."
               ~type_:[ Integer ] ~default:(Int_literal 0) ~minimum:0.
               ~maximum:9007199254740991. () );
           ( "limit",
             Author.schema ~description:"The most conversations a page has."
               ~type_:[ Integer ] ~default:(Int_literal 50) ~minimum:1.
               ~maximum:200. () );
         ]
       ())
