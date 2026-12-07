open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "ResourceSearchFilters"
    (Author.schema ~title:"ResourceSearchFilters"
       ~description:
         "What a text search for resources is told beside its text: \
          MatchResourcesRequest's other members. \
          definitions/tables/client/surface.ml's `match.resources` cases state \
          what is sent for one left out."
       ~type_:[ Object ]
       ~properties:
         [
           ( "archived",
             Author.schema
               ~ref_:
                 (Author.ref_at Match_resources_request.v "/properties/archived")
               () );
           ( "entityType",
             Author.schema
               ~ref_:
                 (Author.ref_at Match_resources_request.v
                    "/properties/entityType")
               () );
           ( "offset",
             Author.schema
               ~ref_:
                 (Author.ref_at Match_resources_request.v "/properties/offset")
               () );
           ( "limit",
             Author.schema
               ~ref_:
                 (Author.ref_at Match_resources_request.v "/properties/limit")
               () );
         ]
       ~additional_properties:(Boolean_schema false) ())
