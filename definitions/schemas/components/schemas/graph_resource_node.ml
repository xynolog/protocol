open Xynolog_protocol_schema

let v =
  Author.component "GraphResourceNode"
    (Author.schema
       ~description:"A resource's presence in the gathered knowledge graph."
       ~type_:[ Object ]
       ~properties:
         [
           ( "id",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:"The resource's ResourceId" () );
           ( "type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "resource" ]
               () );
           ( "label",
             Author.schema
               ~description:
                 "The resource's display name — its raw id when the resource's \
                  view was missing at build time"
               ~type_:[ String ] () );
           ( "entityTypes",
             Author.schema ~description:"Entity types on the resource"
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
           ( "metadata",
             Author.schema ~type_:[ Object ]
               ~additional_properties:(Author.schema ()) () );
         ]
       ~required:[ "id"; "type"; "label" ] ())
