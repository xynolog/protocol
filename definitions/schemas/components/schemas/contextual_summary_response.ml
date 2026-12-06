open Xynolog_protocol_schema

let v =
  Author.component "ContextualSummaryResponse"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ("summary", Author.schema ~type_:[ String ] ());
           ( "relevantFields",
             Author.schema
               ~description:
                 "What the summary is of: the resource the annotation is on, \
                  and the annotation's entity types."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "resourceId",
                     Author.schema ~ref_:(Author.ref Resource_id.v) () );
                   ("resourceName", Author.schema ~type_:[ String ] ());
                   ( "entityTypes",
                     Author.schema ~type_:[ Array ]
                       ~items:(Author.schema ~type_:[ String ] ())
                       () );
                 ]
               ~required:[ "resourceId"; "resourceName"; "entityTypes" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "context",
             Author.schema ~type_:[ Object ]
               ~properties:
                 [
                   ("before", Author.schema ~type_:[ String ] ());
                   ("selected", Author.schema ~type_:[ String ] ());
                   ("after", Author.schema ~type_:[ String ] ());
                 ]
               ~required:[ "selected" ] () );
         ]
       ~required:[ "summary"; "relevantFields"; "context" ]
       ())
