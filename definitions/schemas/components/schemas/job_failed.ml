open Xynolog_protocol_schema

let v =
  Author.component "JobFailed"
    (Author.schema ~description:"A job that failed and will not be retried."
       ~type_:[ Object ]
       ~properties:
         [
           ( "status",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "failed" ]
               () );
           ("metadata", Author.schema ~ref_:(Author.ref Job_metadata.v) ());
           ("params", Author.schema ~ref_:(Author.ref Job_params.v) ());
           ( "startedAt",
             Author.schema
               ~description:
                 "When the last claim was made; absent when it failed without \
                  one."
               ~type_:[ String ] () );
           ( "completedAt",
             Author.schema ~description:"When it failed." ~type_:[ String ] ()
           );
           ( "error",
             Author.schema ~description:"The failure's message."
               ~type_:[ String ] () );
           ("failureClass", Author.schema ~ref_:(Author.ref Failure_class.v) ());
         ]
       ~required:[ "status"; "metadata"; "params"; "completedAt"; "error" ]
       ~additional_properties:(Boolean_schema false) ())
