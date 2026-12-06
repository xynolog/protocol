open Xynolog_protocol_schema

let v =
  Author.component "ListResourcesResponse"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "resources",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~ref_:(Author.ref Resource_descriptor.v) ())
               () );
           ( "total",
             Author.schema ~type_:[ Integer ] ~minimum:0.
               ~maximum:9007199254740991. () );
           ( "offset",
             Author.schema ~type_:[ Integer ] ~minimum:0.
               ~maximum:9007199254740991. () );
           ( "limit",
             Author.schema ~type_:[ Integer ] ~minimum:1.
               ~maximum:9007199254740991. () );
         ]
       ~required:[ "resources"; "total"; "offset"; "limit" ]
       ())
