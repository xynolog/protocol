open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "ErrorData"
    (Author.schema ~title:"ErrorData"
       ~description:
         "The data of a control error: the launcher's code for the failure, \
          one of definitions/tables/errors/codes.ml's control group, and what \
          a client can act on. A request's failure is never only a message."
       ~type_:[ Object ]
       ~properties:
         [
           ( "code",
             Author.schema
               ~description:
                 "Why the request failed: a code of the control group of \
                  definitions/tables/errors/codes.ml."
               ~type_:[ String ] ~codes:[ "control" ] () );
           ( "retryable",
             Author.schema
               ~description:
                 "Whether the same request can succeed sent again unchanged, \
                  once something outside it changes: a start finishes, a \
                  runtime is installed, a stack comes up."
               ~type_:[ Boolean ] () );
           ( "fields",
             Author.schema
               ~description:
                 "For params the contract refuses: each fault, where it is."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Field_fault.v) ())
               () );
           ( "choices",
             Author.schema
               ~description:
                 "For control.target-required and control.target-ambiguous: \
                  each target the request could have meant, to send again with \
                  one."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Target.v) ())
               () );
           ( "supported",
             Author.schema
               ~description:
                 "For control.unsupported-api-version: each version this \
                  launcher speaks."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
           ( "mayStillRun",
             Author.schema
               ~description:
                 "For control.cancelled, and always there: whether the \
                  operation had begun, so that it, or what it started, may \
                  still be running. false: it never ran, and never will."
               ~type_:[ Boolean ] () );
         ]
       ~required:[ "code"; "retryable" ]
       ~additional_properties:(Boolean_schema false) ())
