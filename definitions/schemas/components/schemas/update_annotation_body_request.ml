open Xynolog_protocol_schema

let v =
  Author.component "UpdateAnnotationBodyRequest"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "Resource ID containing the annotation (required for O(1) \
                  Layer 3 lookup)"
               () );
           ( "operations",
             Author.schema
               ~description:"Array of body modification operations to apply"
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Body_operation.v) ())
               ~min_items:1 () );
         ]
       ~required:[ "resourceId"; "operations" ]
       ())
