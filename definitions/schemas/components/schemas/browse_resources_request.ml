open Xynolog_protocol_schema

let v =
  Author.component "BrowseResourcesRequest"
    (Author.schema
       ~description:
         "Request to browse resources with optional filtering and pagination"
       ~type_:[ Object ]
       ~properties:
         [
           ("archived", Author.schema ~type_:[ Boolean ] ());
           ("entityType", Author.schema ~type_:[ String ] ());
           ( "madeForConversation",
             Author.schema
               ~description:
                 "True for the resources that were made for a conversation \
                  alone, its messages and the texts models were given, and \
                  false for all the others. Absent for every resource."
               ~type_:[ Boolean ] () );
           ( "offset",
             Author.schema
               ~description:
                 "How many of the resources the filters admit are passed over \
                  before the page begins."
               ~type_:[ Integer ] ~default:(Int_literal 0) ~minimum:0.
               ~maximum:9007199254740991. () );
           ( "limit",
             Author.schema ~description:"The most resources a page has."
               ~type_:[ Integer ] ~default:(Int_literal 50) ~minimum:1.
               ~maximum:9007199254740991. () );
         ]
       ())
