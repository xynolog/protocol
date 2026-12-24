open Xynolog_protocol_schema

let v =
  Author.component "GraphAnnotationNode"
    (Author.schema
       ~description:
         "An annotation's graph presence. The node IS the annotation as the \
          graph holds it, so the W3C object is required: its target's \
          selectors are there, which is what lets a client place context \
          annotations without a second fetch, and a link in its body is \
          without the passage it names, which `browse:annotation-requested` \
          gives. Citations ride here too: an inbound reference is its linking \
          annotation, anchored by an `annotation-of` edge to the resource it \
          lives on and a `cites` edge to the focal resource."
       ~type_:[ Object ]
       ~properties:
         [
           ( "id",
             Author.schema
               ~ref_:(Author.ref Annotation_id.v)
               ~description:"The AnnotationId — the same value as annotation.id"
               () );
           ( "type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "annotation" ]
               () );
           ( "label",
             Author.schema
               ~description:"The annotation's motivation, as a display label"
               ~type_:[ String ] () );
           ( "entityTypes",
             Author.schema ~description:"Entity types carried by the annotation"
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
           ("annotation", Author.schema ~ref_:(Author.ref Annotation.v) ());
           ( "metadata",
             Author.schema ~type_:[ Object ]
               ~additional_properties:(Author.schema ()) () );
         ]
       ~required:[ "id"; "type"; "label"; "annotation" ]
       ())
