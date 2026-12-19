open Xynolog_protocol_schema

let v =
  Author.component "GetReferencedByResponse"
    (Author.schema
       ~description:
         "One page of the annotations elsewhere that refer to a resource."
       ~type_:[ Object ]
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
           ( "total",
             Author.schema
               ~description:
                 "How many annotations refer to the resource in all, of the \
                  motivation the request states where it states one, and not \
                  only on this page."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "offset",
             Author.schema
               ~description:
                 "How many of the annotations that refer to the resource were \
                  passed over before this page, as the request stated."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "limit",
             Author.schema ~description:"The limit the page was made with."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
         ]
       ~required:[ "referencedBy"; "total"; "offset"; "limit" ]
       ())
