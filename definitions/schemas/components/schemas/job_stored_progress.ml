open Xynolog_protocol_schema

let v =
  Author.component "JobStoredProgress"
    (Author.schema
       ~description:
         "How far an attempt at a job got: the last JobProgress its holder \
          reported, or an empty object where they reported none."
       ~any_of:
         [
           Author.schema ~ref_:(Author.ref Job_progress.v) ();
           Author.schema ~type_:[ Object ] ~max_properties:0 ();
         ]
       ())
