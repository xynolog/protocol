open Xynolog_protocol_schema

let v =
  Author.component "JobListRequest"
    (Author.schema
       ~description:
         "Asks for one page of the jobs the queue has, oldest first: the open \
          ones, and each that ended, for as long as the queue keeps it."
       ~type_:[ Object ]
       ~properties:
         [
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "Only the jobs asked for of this resource, their \
                  `params.resourceId`. Absent: the whole knowledge base's."
               () );
           ( "after",
             Author.schema
               ~ref_:(Author.ref Job_position.v)
               ~description:
                 "Where the page begins: with the first job after this place, \
                  the `next` of the page before. Absent: with the oldest job."
               () );
           ( "limit",
             Author.schema ~description:"The most jobs the page has."
               ~type_:[ Integer ] ~minimum:1. ~maximum:200. () );
         ]
       ~required:[ "limit" ] ~additional_properties:(Boolean_schema false) ())
