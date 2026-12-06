open Xynolog_protocol_schema

let v =
  Author.component "InferenceLimitsResult"
    (Author.schema
       ~description:
         "The inference limits one service discovered for the engines it holds \
          a client for. An engine whose discovery is currently unavailable is \
          absent."
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ( "limits",
                     Author.schema ~type_:[ Array ]
                       ~items:
                         (Author.schema ~ref_:(Author.ref Engine_limits.v) ())
                       () );
                 ]
               ~required:[ "limits" ] () );
         ]
       ~required:[ "response" ] ())
