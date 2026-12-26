open Xynolog_protocol_schema

let v =
  Author.component "YieldJobDone"
    (Author.schema
       ~description:
         "What a `yield` job that yields a resource reports when it has made \
          it. Which resource that is, is no part of it: the record says that."
       ~type_:[ Object ]
       ~properties:
         [
           ( "truncated",
             Author.schema
               ~description:
                 "True when the work stopped at its length limit: the resource \
                  is cut off, not complete. Required, because whoever made it \
                  always knows: software that a model wrote it for, by the \
                  provider's stopReason ('max_tokens' → true)."
               ~type_:[ Boolean ] () );
           ( "citations",
             Author.schema
               ~description:
                 "The citations made: the annotations committed on the \
                  generated resource, each linking a claim to what it cites. 0 \
                  when the job did not ask for `cite`."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "citationsDropped",
             Author.schema
               ~description:
                 "The citations written in the document uploaded that were not \
                  made, whatever the reason: a source the context did not \
                  show, a claim that could not be placed in the document, or a \
                  source the claim had named already. 0 when the job did not \
                  ask for `cite`."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
         ]
       ~required:[ "truncated"; "citations"; "citationsDropped" ]
       ~additional_properties:(Boolean_schema false) ())
