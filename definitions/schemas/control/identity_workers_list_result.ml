open Xynolog_protocol_schema

let v =
  Author.schema_file "control" "IdentityWorkersListResult"
    (Author.schema ~title:"IdentityWorkersListResult"
       ~description:
         "The workers other people run that the selected knowledge base lets \
          in. This machine's own are workers.list's."
       ~type_:[ Object ]
       ~properties:
         [
           ( "workers",
             Author.schema ~description:"Their accounts, sorted by name."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Identity_worker.v) ())
               () );
         ]
       ~required:[ "workers" ] ~additional_properties:(Boolean_schema false) ())
