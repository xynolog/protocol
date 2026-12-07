open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "GatherResourceOptions"
    (Author.schema ~title:"GatherResourceOptions"
       ~description:
         "What gathering the context of a resource is told beside the \
          resource: GatherResourceRequestOptions, each member of which a \
          caller may leave out. definitions/tables/client/surface.ml's \
          `gather.resource` cases state what is sent for one left out."
       ~type_:[ Object ]
       ~properties:
         [
           ( "depth",
             Author.schema
               ~ref_:
                 (Author.ref_at Gather_resource_request_options.v
                    "/properties/depth")
               () );
           ( "maxResources",
             Author.schema
               ~ref_:
                 (Author.ref_at Gather_resource_request_options.v
                    "/properties/maxResources")
               () );
           ( "includeContent",
             Author.schema
               ~ref_:
                 (Author.ref_at Gather_resource_request_options.v
                    "/properties/includeContent")
               () );
           ( "includeSummary",
             Author.schema
               ~ref_:
                 (Author.ref_at Gather_resource_request_options.v
                    "/properties/includeSummary")
               () );
           ( "excludeEntityTypes",
             Author.schema
               ~ref_:
                 (Author.ref_at Gather_resource_request_options.v
                    "/properties/excludeEntityTypes")
               () );
         ]
       ~additional_properties:(Boolean_schema false) ())
