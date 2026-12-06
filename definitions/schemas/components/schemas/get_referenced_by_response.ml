open Xynolog_protocol_schema

let v =
  Author.component "GetReferencedByResponse"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "referencedBy",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~ref_:
                      (Author.ref
                         Get_referenced_by_response_referenced_by_item.v)
                    ())
               () );
         ]
       ~required:[ "referencedBy" ] ())
