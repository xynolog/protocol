open Xynolog_protocol_schema

let v =
  Author.component "MatchSearchResult"
    (Author.schema
       ~description:
         "Search results payload emitted on match:search-results SSE channel."
       ~type_:[ Object ]
       ~properties:
         [
           ("referenceId", Author.schema ~ref_:(Author.ref Annotation_id.v) ());
           ( "response",
             Author.schema ~description:"The scored candidates, best first."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Scored_resource.v) ())
               () );
         ]
       ~required:[ "referenceId"; "response" ]
       ())
