open Xynolog_protocol_schema

let v =
  Author.component "ListConversationsResponse"
    (Author.schema
       ~description:"One page of the knowledge base's conversations."
       ~type_:[ Object ]
       ~properties:
         [
           ( "conversations",
             Author.schema
               ~description:
                 "The conversation with the latest turn first, and by id where \
                  two were added to at one moment."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~ref_:(Author.ref Conversation_summary.v) ())
               () );
           ( "total",
             Author.schema
               ~description:
                 "How many conversations the request asks for in all, and not \
                  only on this page."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "offset",
             Author.schema
               ~description:
                 "How many were passed over before this page, as the request \
                  stated."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "limit",
             Author.schema ~description:"The limit the page was made with."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
         ]
       ~required:[ "conversations"; "total"; "offset"; "limit" ]
       ())
