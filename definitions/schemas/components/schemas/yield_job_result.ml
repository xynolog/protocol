open Xynolog_protocol_schema

let v =
  Author.component "YieldJobResult"
    (Author.schema
       ~description:
         "What a `yield` job reports when it concludes without failing: the \
          resource it made, or a decline. Neither names its kind: a decline is \
          the one with `declined`."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Yield_job_done.v) ();
           Author.schema ~ref_:(Author.ref Job_declined.v) ();
         ]
       ())
