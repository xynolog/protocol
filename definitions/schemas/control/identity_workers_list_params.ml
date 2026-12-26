open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "IdentityWorkersListParams"
    (Author.schema ~title:"IdentityWorkersListParams"
       ~description:
         "List the workers other people run that one local knowledge base's \
          launcher-managed Keycloak realm lets in."
       ~type_:[ Object ]
       ~properties:
         [
           ( "apiVersion",
             Author.schema ~ref_:(Author.ref Api_version.v)
               ~description:
                 "The version of the control API the request is written to."
               () );
           ("target", Author.schema ~ref_:(Author.ref Local_target.v) ());
         ]
       ~required:[ "apiVersion"; "target" ]
       ~additional_properties:(Boolean_schema false) ())
