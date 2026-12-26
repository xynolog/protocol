open Xynolog_protocol_schema

let v =
  Author.component "MarkDelegateTimeoutEvent"
    (Author.schema
       ~description:
         "The payload of `mark:delegate-timeout`, a client-local signal: no \
          change of a delegated job was announced for longer than \
          definitions/tables/client/timing.ml's `delegateSilenceMs`. A job \
          that failed is announced, and never produces this."
       ~type_:[ Object ]
       ~properties:
         [
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:"The resource the job was delegated for." () );
           ("motivation", Author.schema ~ref_:(Author.ref Motivation.v) ());
         ]
       ~required:[ "resourceId"; "motivation" ]
       ())
