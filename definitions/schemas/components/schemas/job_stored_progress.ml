open Xynolog_protocol_schema

let v =
  Author.component "JobStoredProgress"
    (Author.schema
       ~description:
         "A running job's progress as the dispatcher stores it: the last \
          JobProgress its worker reported with `job:report-progress`, or an \
          empty object before the first report."
       ~any_of:
         [
           Author.schema ~ref_:(Author.ref Job_progress.v) ();
           Author.schema ~type_:[ Object ] ~max_properties:0 ();
         ]
       ())
