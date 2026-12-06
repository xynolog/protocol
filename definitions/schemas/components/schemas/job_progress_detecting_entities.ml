open Xynolog_protocol_schema

let v =
  Author.component "JobProgressDetectingEntities"
    (Author.schema ~description:"Entity detection, one entity type at a time."
       ~type_:[ Object ]
       ~properties:
         [
           ( "code",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "detecting-entities" ]
               () );
           ( "entityType",
             Author.schema ~description:"Entity type currently being detected"
               ~type_:[ String ] () );
         ]
       ~required:[ "code"; "entityType" ] ())
