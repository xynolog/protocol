open Xynolog_protocol_schema

let v =
  Author.component "MatchResourcesRequest"
    (Author.schema
       ~description:
         "Request to search the knowledge base's resources by text. The \
          Librarian answers: it matches the text lexically, and when nothing \
          matches, by meaning."
       ~type_:[ Object ]
       ~properties:
         [
           ( "search",
             Author.schema ~description:"The text to search for."
               ~type_:[ String ] () );
           ("archived", Author.schema ~type_:[ Boolean ] ());
           ("entityType", Author.schema ~type_:[ String ] ());
           ( "offset",
             Author.schema
               ~description:
                 "How many of the resources the search finds are passed over \
                  before the page begins."
               ~type_:[ Integer ] ~default:(Int_literal 0) ~minimum:0.
               ~maximum:9007199254740991. () );
           ( "limit",
             Author.schema ~description:"The most resources a page has."
               ~type_:[ Integer ] ~default:(Int_literal 50) ~minimum:1.
               ~maximum:2e+02 () );
         ]
       ~required:[ "search" ] ())
