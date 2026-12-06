open Xynolog_protocol_schema

let v =
  Author.component "GetEntityTypesResponse"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "entityTypes",
             Author.schema ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
         ]
       ~required:[ "entityTypes" ] ())
