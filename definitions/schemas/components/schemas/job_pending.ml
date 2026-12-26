open Xynolog_protocol_schema

let v =
  Author.component "JobPending"
    (Author.schema
       ~description:
         "A job waiting for a worker to claim it, or for its resource to have \
          what the job needs."
       ~type_:[ Object ]
       ~properties:
         [
           ( "status",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "pending" ]
               () );
           ("metadata", Author.schema ~ref_:(Author.ref Job_metadata.v) ());
           ("params", Author.schema ~ref_:(Author.ref Job_params.v) ());
         ]
       ~required:[ "status"; "metadata"; "params" ]
       ~additional_properties:(Boolean_schema false) ())
