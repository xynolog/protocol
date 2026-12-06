open Xynolog_protocol_schema

let v =
  Author.component "MarkRequestedEvent"
    (Author.schema
       ~description:
         "Emitted when the user requests a new mark (annotation) on a resource"
       ~type_:[ Object ]
       ~properties:
         [
           ( "source",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "The '@id' of the resource the mark belongs to (W3C \
                  target.source). Routes the event to the right viewer/state \
                  unit when a host mounts many viewers on one session."
               () );
           ( "selector",
             Author.schema
               ~ref_:(Author.ref Annotation_selector.v)
               ~description:"One or more W3C selectors" () );
           ("motivation", Author.schema ~ref_:(Author.ref Motivation.v) ());
         ]
       ~required:[ "source"; "selector"; "motivation" ]
       ())
