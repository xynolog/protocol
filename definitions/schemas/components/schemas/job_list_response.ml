open Xynolog_protocol_schema

let v =
  Author.component "JobListResponse"
    (Author.schema ~description:"One page of the knowledge base's open jobs."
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
                 "How many open jobs there were, of the resource the request \
                  names where it names one, when the page was read."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "offset",
             Author.schema ~description:"The request's." ~type_:[ Integer ]
               ~minimum:0. ~maximum:9007199254740991. () );
           ( "limit",
             Author.schema ~description:"The request's." ~type_:[ Integer ]
               ~minimum:1. ~maximum:200. () );
         ]
       ~required:[ "jobs"; "total"; "offset"; "limit" ]
       ~additional_properties:(Boolean_schema false) ())
