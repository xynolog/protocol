open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "IdentityWorkersRevokeParams"
    (Author.schema ~title:"IdentityWorkersRevokeParams"
       ~description:"Take back what identity.workers.grant gave."
       ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Api_version.v)
               ~description:
                 "The version of the control API the request is written to."
               () );
           ("target", Author.schema ~ref_:(Author.ref Local_target.v) ());
           ( "name",
             Author.schema ~ref_:(Author.ref Worker_name.v)
               ~description:"The worker, as this knowledge base calls it." () );
         ]
       ~required:[ "apiVersion"; "target"; "name" ]
       ~additional_properties:(Boolean_schema false) ())
