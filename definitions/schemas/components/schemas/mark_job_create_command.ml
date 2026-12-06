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
           ( "_roles",
             Author.schema
               ~description:
                 "The emitter's roles, injected by the gateway when it has \
                  any. Clients do not set this."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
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
