open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "MatchSearchOptions"
    (Author.schema ~title:"MatchSearchOptions"
       ~description:
         "What a search for what a reference could refer to is told beside the \
          reference and its context: MatchSearchRequest's other members. \
          definitions/tables/client/surface.ml's `match.search` cases state \
          what is sent for one left out."
       ~type_:[ Object ]
       ~properties:
         [
           ( "limit",
             Author.schema
               ~ref_:(Author.ref_at Match_search_request.v "/properties/limit")
               () );
           ( "useSemanticScoring",
             Author.schema
               ~ref_:
                 (Author.ref_at Match_search_request.v
                    "/properties/useSemanticScoring")
               () );
         ]
       ~additional_properties:(Boolean_schema false) ())
