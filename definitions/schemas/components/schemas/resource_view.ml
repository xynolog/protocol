open Xynolog_protocol_schema

let v =
  Author.component "ResourceView"
    (Author.schema
       ~description:
         "A resource's materialized view: the file the Archivist writes at \
          `resources/<ab>/<cd>/<resourceId>.json` under the knowledge base's \
          state directory, and every reader of that file reads. It is what the \
          resource's events add up to, and is rebuilt from the event log \
          whenever it is missing. Written as JSON indented by two spaces, by \
          writing a sibling temporary file and renaming it onto the path, so a \
          reader sees a whole document or none."
       ~type_:[ Object ]
       ~properties:
         [
           ( "resource",
             Author.schema ~ref_:(Author.ref Resource_descriptor.v) () );
           ( "annotations",
             Author.schema ~ref_:(Author.ref Resource_annotations.v) () );
           ( "lastSequence",
             Author.schema
               ~description:
                 "The sequence number of the last event applied. A graph read \
                  that follows a write waits for the graph projection to reach \
                  it."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
         ]
       ~required:[ "resource"; "annotations"; "lastSequence" ]
       ~additional_properties:(Boolean_schema false) ())
