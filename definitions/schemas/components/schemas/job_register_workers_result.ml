open Xynolog_protocol_schema

let v =
  Author.component "JobRegisterWorkersResult"
    (Author.schema
       ~description:
         "The reply to `job:register-workers`: what the account's workers \
          hold, whichever registration they claimed under. A job that the \
          account took by its id is not among them."
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ( "held",
                     Author.schema ~type_:[ Array ]
                       ~items:(Author.schema ~ref_:(Author.ref Job_held.v) ())
                       () );
                 ]
               ~required:[ "held" ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "response" ] ~additional_properties:(Boolean_schema false) ())
