open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "IdentityWorker"
    (Author.schema ~title:"IdentityWorker"
       ~description:
         "The account of a worker somebody else runs, in a knowledge base's \
          launcher-managed identity realm. Its key is never included."
       ~type_:[ Object ]
       ~properties:
         [
           ("name", Author.schema ~ref_:(Author.ref Worker_name.v) ());
           ( "identity",
             Author.schema
               ~ref_:(Author.ref_at Identity_user.v "/properties/identity")
               () );
           ( "enabled",
             Author.schema
               ~ref_:(Author.ref_at Identity_user.v "/properties/enabled")
               () );
         ]
       ~required:[ "name"; "identity"; "enabled" ]
       ~additional_properties:(Boolean_schema false) ())
