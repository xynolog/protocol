open Xynolog_protocol_schema

let v =
  Author.component "YieldJobResult"
    (Author.schema
       ~description:
         "What a `yield` job reports when it concludes without failing: the \
          resource it made, what became of the anchored text it was to add, or \
          a decline. None names its kind: each is told by what it alone \
          carries, a decline by `declined`."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Yield_job_done.v) ();
           Author.schema ~ref_:(Author.ref Anchored_text_job_done.v) ();
           Author.schema ~ref_:(Author.ref Job_declined.v) ();
         ]
       ())
