open Xynolog_protocol_schema

let v =
  Author.component "MatchSearchRequest"
    (Author.schema
       ~description:
         "Request payload sent on the match:search-request bus channel to find \
          candidate matches."
       ~type_:[ Object ]
       ~properties:
         [
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "Resource ID the reference annotation belongs to. Used to \
                  scope result events on the EventBus so the events-stream \
                  delivers them to participants viewing this resource."
               () );
           ( "referenceId",
             Author.schema
               ~ref_:(Author.ref Annotation_id.v)
               ~description:
                 "Annotation ID of the reference to search candidates for"
               () );
           ( "context",
             Author.schema
               ~ref_:(Author.ref Gathered_context.v)
               ~description:"Gathered context for the reference annotation" ()
           );
           ( "limit",
             Author.schema
               ~description:"Maximum number of candidate results to return"
               ~type_:[ Integer ] ~minimum:1. ~maximum:2e+02 () );
           ( "useSemanticScoring",
             Author.schema
               ~description:
                 "Enable semantic similarity scoring in addition to keyword \
                  matching"
               ~type_:[ Boolean ] ~default:(Bool_literal true) () );
         ]
       ~required:[ "resourceId"; "referenceId"; "context" ]
       ())
