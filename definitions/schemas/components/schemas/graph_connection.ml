open Xynolog_protocol_schema

let v =
  Author.component "GraphConnection"
    (Author.schema
       ~description:
         "An edge out of a knowledge graph's main resource that is no \
          citation, and the node at its other end."
       ~type_:[ Object ]
       ~properties:
         [
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
           ( "resourceName",
             Author.schema
               ~description:
                 "The name of the edge's target: its node's label, or its id \
                  where the graph has no node for it."
               ~type_:[ String ] () );
           ( "entityTypes",
             Author.schema
               ~description:
                 "The entity types of the target's node, none where it has no \
                  node or its node states none."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
           ( "bidirectional",
             Author.schema
               ~description:"The edge's flag, false where it states none."
               ~type_:[ Boolean ] () );
         ]
       ~required:
         [ "resourceId"; "resourceName"; "entityTypes"; "bidirectional" ]
       ~additional_properties:(Boolean_schema false) ())
