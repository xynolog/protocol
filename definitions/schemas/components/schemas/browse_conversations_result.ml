open Xynolog_protocol_schema

let v =
  Author.component "BrowseConversationsResult"
    (Author.schema ~description:"Result of browsing conversations"
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~ref_:(Author.ref List_conversations_response.v) ()
           );
         ]
       ~required:[ "response" ] ())
