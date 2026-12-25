open Xynolog_protocol_schema

let v =
  Author.component "JobListResponse"
    (Author.schema ~description:"One page of the jobs the queue has."
       ~type_:[ Object ]
       ~properties:
         [
           ( "jobs",
             Author.schema
               ~description:
                 "The page: each job as `job:status-result` gives it, oldest \
                  `metadata.created` first, and by id among equals."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Job.v) ())
               () );
           ( "total",
             Author.schema
               ~description:
                 "How many jobs the queue had, of the resource the request \
                  names where it names one, when the page was read."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "limit",
             Author.schema ~description:"The request's." ~type_:[ Integer ]
               ~minimum:1. ~maximum:200. () );
           ( "next",
             Author.schema
               ~ref_:(Author.ref Job_position.v)
               ~description:
                 "Where the next page begins, for its request's `after`: the \
                  place of the last job this page gives or passes over. \
                  Absent: no job comes after it. A page with a `next` may have \
                  fewer jobs than its `limit`, or none."
               () );
         ]
       ~required:[ "jobs"; "total"; "limit" ]
       ~additional_properties:(Boolean_schema false) ())
