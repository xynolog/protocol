open Xynolog_protocol_schema

let v =
  Author.component "YieldJobResult"
    (Author.schema
       ~description:
         "What the holder of a `yield` job says of it once it is done: how its \
          resource was written, what became of the anchored text it was to \
          add, or a decline. None names its kind: each is told by what it \
          alone carries, a decline by `declined`."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Yield_job_done.v) ();
           Author.schema ~ref_:(Author.ref Anchored_text_job_done.v) ();
           Author.schema ~ref_:(Author.ref Job_declined.v) ();
         ]
       ())
