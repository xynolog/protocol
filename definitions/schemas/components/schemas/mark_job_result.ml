open Xynolog_protocol_schema

let v =
  Author.component "MarkJobResult"
    (Author.schema
       ~description:
         "What the holder of a `mark` job says of it once it is done: its \
          counts, or a decline. Neither names its kind: a decline is the one \
          with `declined`."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Mark_job_done.v) ();
           Author.schema ~ref_:(Author.ref Job_declined.v) ();
         ]
       ())
