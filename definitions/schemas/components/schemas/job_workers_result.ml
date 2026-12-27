open Xynolog_protocol_schema

let v =
  Author.component "JobWorkersResult"
    (Author.schema
       ~description:
         "The reply to `job:workers-requested`: each account that has said \
          what it takes."
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ( "accounts",
                     Author.schema ~type_:[ Array ]
                       ~items:
                         (Author.schema
                            ~ref_:(Author.ref Job_workers_of_account.v)
                            ())
                       () );
                 ]
               ~required:[ "accounts" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "response" ] ~additional_properties:(Boolean_schema false) ())
