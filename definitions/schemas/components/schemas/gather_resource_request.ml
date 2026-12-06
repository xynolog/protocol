open Xynolog_protocol_schema

let v =
  Author.component "GatherResourceRequest"
    (Author.schema
       ~description:
         "Request payload sent on the gather:resource-requested bus channel to \
          gather context for a resource."
       ~type_:[ Object ]
       ~properties:
         [
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "Branded ResourceId of the resource to gather context for"
               () );
           ( "options",
             Author.schema
               ~ref_:(Author.ref Gather_resource_request_options.v)
               () );
         ]
       ~required:[ "resourceId"; "options" ]
       ())
