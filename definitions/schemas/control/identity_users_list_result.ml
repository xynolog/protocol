open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "IdentityUsersListResult"
    (Author.schema ~title:"IdentityUsersListResult"
       ~description:
         "Accounts in the selected knowledge base's launcher-managed identity \
          realm."
       ~type_:[ Object ]
       ~properties:
         [
           ( "users",
             Author.schema ~description:"Accounts, sorted by sign-in name."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Identity_user.v) ())
               () );
         ]
       ~required:[ "users" ] ~additional_properties:(Boolean_schema false) ())
