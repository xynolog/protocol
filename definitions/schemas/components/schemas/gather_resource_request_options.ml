open Xynolog_protocol_schema

let v =
  Author.component "GatherResourceRequestOptions"
    (Author.schema ~description:"Gathering configuration" ~type_:[ Object ]
       ~properties:
         [
           ( "depth",
             Author.schema
               ~description:
                 "How many links out from the resource the knowledge graph \
                  reaches, nearest first: 1 is what the resource links to and \
                  what cites it, and each further link out adds what those \
                  link to and what cites them"
               ~type_:[ Integer ] ~minimum:1. ~maximum:3. () );
           ( "maxResources",
             Author.schema
               ~description:"Maximum number of related resources to include"
               ~type_:[ Integer ] ~minimum:1. ~maximum:2e+02 () );
           ( "includeContent",
             Author.schema
               ~description:
                 "Whether to include resource content in the gathered result"
               ~type_:[ Boolean ] () );
           ( "includeSummary",
             Author.schema
               ~description:
                 "Whether to include resource summaries in the gathered result"
               ~type_:[ Boolean ] () );
           ( "excludeEntityTypes",
             Author.schema
               ~description:
                 "Entity types to exclude from the semantic recall built into \
                  this context (caller-supplied; e.g. a chat consumer passes \
                  ['Question'] so prior questions never ground answer \
                  generation). Optional; default none."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
         ]
       ~required:[ "depth"; "maxResources"; "includeContent"; "includeSummary" ]
       ())
