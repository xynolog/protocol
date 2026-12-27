open Xynolog_protocol_schema

let v =
  Author.component "MarkJobDescription"
    (Author.schema
       ~description:"A `mark` job: annotate one resource for one motivation."
       ~type_:[ Object ]
       ~properties:
         [
           ( "jobType",
             Author.schema ~type_:[ String ] ~enum:[ String_literal "mark" ] ()
           );
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:"The resource to annotate." () );
           ("params", Author.schema ~ref_:(Author.ref Mark_job_params.v) ());
         ]
       ~required:[ "jobType"; "resourceId"; "params" ]
       ~additional_properties:(Boolean_schema false) ())
