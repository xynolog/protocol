open Xynolog_protocol_schema

let v =
  Author.component "MarkJobResult"
    (Author.schema
       ~description:
         "What a `mark` job reports when it concludes without failing: its \
          counts, or a decline. Neither names its kind: a decline is the one \
          with `declined`."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Mark_job_done.v) ();
           Author.schema ~ref_:(Author.ref Job_declined.v) ();
         ]
       ())
