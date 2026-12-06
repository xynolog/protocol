open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "IdentityUsersListParams"
    (Author.schema ~title:"IdentityUsersListParams"
       ~description:
         "List accounts in one local knowledge base's launcher-managed \
          Keycloak realm."
       ~type_:[ Object ]
       ~properties:
         [
           ("apiVersion", Author.schema ~ref_:(Author.ref Api_version.v) ());
           ("target", Author.schema ~ref_:(Author.ref Local_target.v) ());
         ]
       ~required:[ "apiVersion"; "target" ]
       ~additional_properties:(Boolean_schema false) ())
