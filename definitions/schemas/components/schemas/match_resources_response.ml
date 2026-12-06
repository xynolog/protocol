open Xynolog_protocol_schema

let v =
  Author.component "MatchResourcesResponse"
    (Author.schema
       ~description:
         "One page of the resources a text search found, and which kind of \
          answer it is."
       ~type_:[ Object ]
       ~properties:
         [
           ( "resources",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~ref_:(Author.ref Resource_descriptor.v) ())
               () );
           ( "total",
             Author.schema
               ~description:
                 "How many resources the search found in all, and not only on \
                  this page."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "offset",
             Author.schema
               ~description:
                 "How many of the resources the search found were passed over \
                  before this page, as the request stated."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "limit",
             Author.schema ~description:"The limit the search was made with."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ( "matchKind",
             Author.schema
               ~description:
                 "What kind of answer this is: 'lexical' — the resources \
                  matched the query text; 'semantic' — no lexical match \
                  existed, and these resources discuss the query per the \
                  vector index. Required so every producer labels its answer; \
                  a UI can render semantic results as a different kind of page \
                  ('no title matches, but these documents discuss it')."
               ~type_:[ String ]
               ~enum:[ String_literal "lexical"; String_literal "semantic" ]
               () );
         ]
       ~required:[ "resources"; "total"; "offset"; "limit"; "matchKind" ]
       ())
