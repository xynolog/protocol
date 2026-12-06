open Xynolog_protocol_schema

let v =
  Author.component "MarkDelegateTimeoutEvent"
    (Author.schema
       ~description:
         "The payload of `mark:delegate-timeout`, a client-local signal: a \
          delegated job went silent past its deadline, with no progress, no \
          completion and no `job:fail`. A real job failure arrives as \
          `job:fail` and never produces this."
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
