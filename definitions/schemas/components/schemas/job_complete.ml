open Xynolog_protocol_schema

let v =
  Author.component "JobComplete"
    (Author.schema ~description:"A job its worker completed." ~type_:[ Object ]
       ~properties:
         [
           ( "status",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "complete" ]
               () );
           ("metadata", Author.schema ~ref_:(Author.ref Job_metadata.v) ());
           ("params", Author.schema ~ref_:(Author.ref Job_params.v) ());
           ( "startedAt",
             Author.schema
               ~description:"When the claim that completed it was made."
               ~type_:[ String ] () );
           ( "completedAt",
             Author.schema ~description:"When it completed." ~type_:[ String ]
               () );
           ("result", Author.schema ~ref_:(Author.ref Job_stored_result.v) ());
         ]
       ~required:
         [
           "status"; "metadata"; "params"; "startedAt"; "completedAt"; "result";
         ]
       ~additional_properties:(Boolean_schema false) ())
