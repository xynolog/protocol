open Xynolog_protocol_schema

let v =
  Author.component "GraphCiter"
    (Author.schema
       ~description:
         "A resource an annotation on which cites a knowledge graph's main \
          resource."
       ~type_:[ Object ]
       ~properties:
         [
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
           ( "resourceName",
             Author.schema
               ~description:
                 "Its node's label, or its id where the graph has no node for \
                  it."
               ~type_:[ String ] () );
         ]
       ~required:[ "resourceId"; "resourceName" ]
       ~additional_properties:(Boolean_schema false) ())
