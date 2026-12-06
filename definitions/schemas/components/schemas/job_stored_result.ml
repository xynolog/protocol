open Xynolog_protocol_schema

let v =
  Author.component "JobStoredResult"
    (Author.schema
       ~description:
         "A completed job's result as the dispatcher stores it: the result its \
          worker reported with `job:complete`, or an empty object when it \
          reported none."
       ~any_of:
         [
           Author.schema ~ref_:(Author.ref Job_result.v) ();
           Author.schema ~type_:[ Object ] ~max_properties:0 ();
         ]
       ())
