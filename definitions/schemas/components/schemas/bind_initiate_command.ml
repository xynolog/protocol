open Xynolog_protocol_schema

let v =
  Author.component "BindInitiateCommand"
    (Author.schema
       ~description:
         "Command payload sent on the bind:initiate bus channel to start a \
          bind flow."
       ~type_:[ Object ]
       ~properties:
         [
           ( "annotationId",
             Author.schema
               ~ref_:(Author.ref Annotation_id.v)
               ~description:"Branded AnnotationId of the annotation being bound"
               () );
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:"Branded ResourceId of the resource being bound to"
               () );
           ( "defaultTitle",
             Author.schema ~description:"Default title for the bound annotation"
               ~type_:[ String ] () );
           ( "entityTypes",
             Author.schema
               ~description:"Entity types to associate with the annotation"
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
         ]
       ~required:[ "annotationId"; "resourceId"; "defaultTitle"; "entityTypes" ]
       ())
