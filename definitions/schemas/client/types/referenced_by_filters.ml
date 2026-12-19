open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "ReferencedByFilters"
    (Author.schema ~title:"ReferencedByFilters"
       ~description:
         "What a reading of what refers to a resource is told beside the \
          resource: GatherReferencedByRequest's other members. \
          definitions/tables/client/surface.ml's `gather.referencedBy` cases \
          state what is sent for one left out."
       ~type_:[ Object ]
       ~properties:
         [
           ( "motivation",
             Author.schema
               ~ref_:
                 (Author.ref_at Gather_referenced_by_request.v
                    "/properties/motivation")
               () );
           ( "offset",
             Author.schema
               ~ref_:
                 (Author.ref_at Gather_referenced_by_request.v
                    "/properties/offset")
               () );
           ( "limit",
             Author.schema
               ~ref_:
                 (Author.ref_at Gather_referenced_by_request.v
                    "/properties/limit")
               () );
         ]
       ~additional_properties:(Boolean_schema false) ())
