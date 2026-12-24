open Xynolog_protocol_schema

let v =
  Author.component "JobListRequest"
    (Author.schema
       ~description:
         "Asks for one page of the knowledge base's open jobs, those `pending` \
          or `running`, oldest first."
       ~type_:[ Object ]
       ~properties:
         [
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "Only the jobs asked for of this resource, their \
                  `params.resourceId`. Absent: the whole knowledge base's."
               () );
           ( "offset",
             Author.schema
               ~description:
                 "How many of the open jobs are passed over before the page \
                  begins."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "limit",
             Author.schema ~description:"The most jobs the page has."
               ~type_:[ Integer ] ~minimum:1. ~maximum:200. () );
         ]
       ~required:[ "offset"; "limit" ]
       ~additional_properties:(Boolean_schema false) ())
