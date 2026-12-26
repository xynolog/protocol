open Xynolog_protocol_schema

let v =
  Author.component "MarkJobCreateCommand"
    (Author.schema
       ~description:
         "Create a `mark` job: annotate one resource for one motivation."
       ~type_:[ Object ]
       ~properties:
         [
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "The emitter's verified DID, injected by the gateway. Clients \
                  do not set this."
               () );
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
