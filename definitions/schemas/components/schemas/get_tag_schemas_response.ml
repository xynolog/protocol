open Xynolog_protocol_schema

let v =
  Author.component "GetTagSchemasResponse"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "tagSchemas",
             Author.schema ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Tag_schema.v) ())
               () );
         ]
       ~required:[ "tagSchemas" ] ())
