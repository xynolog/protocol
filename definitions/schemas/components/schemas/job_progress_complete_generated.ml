open Xynolog_protocol_schema

let v =
  Author.component "JobProgressCompleteGenerated"
    (Author.schema
       ~description:
         "Generation's terminal success. Deliberately generic — the client \
          already holds the title it typed, and the outcome (name + resource \
          link) travels on job:complete, not on progress. `truncated` \
          qualifies the completion: the same bit `YieldJobDone.truncated` \
          carries, so the two surfaces cannot drift."
       ~type_:[ Object ]
       ~properties:
         [
           ( "code",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "complete-generated" ]
               () );
           ( "truncated",
             Author.schema
               ~description:
                 "True when the model stopped at the maxTokens ceiling — the \
                  artifact is cut off, not complete."
               ~type_:[ Boolean ] () );
         ]
       ~required:[ "code"; "truncated" ] ())
