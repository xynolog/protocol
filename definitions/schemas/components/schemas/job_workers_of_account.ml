open Xynolog_protocol_schema

let v =
  Author.component "JobWorkersOfAccount"
    (Author.schema
       ~description:
         "The workers one account runs, as it said last. It says what the \
          account takes, and not that it is there now."
       ~type_:[ Object ]
       ~properties:
         [
           ( "account",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "The account's DID, which holds what its workers claim."
               () );
           ( "registeredAt",
             Author.schema
               ~description:"When it said so, as an ISO 8601 timestamp."
               ~type_:[ String ] () );
           ( "workers",
             Author.schema ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Job_worker.v) ())
               ~max_items:256 () );
         ]
       ~required:[ "account"; "registeredAt"; "workers" ]
       ~additional_properties:(Boolean_schema false) ())
