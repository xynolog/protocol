open Xynolog_protocol_schema

let v =
  Author.component "GatherReferencedByResult"
    (Author.schema
       ~description:
         "A page of the annotations elsewhere that refer to a resource"
       ~type_:[ Object ]
       ~properties:
         [
           ( "response",
             Author.schema ~ref_:(Author.ref Get_referenced_by_response.v) () );
         ]
       ~required:[ "response" ] ())
