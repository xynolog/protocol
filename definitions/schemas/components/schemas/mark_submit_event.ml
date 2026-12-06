open Xynolog_protocol_schema

let v =
  Author.component "MarkSubmitEvent"
    (Author.schema
       ~description:"Emitted when a mark is submitted with its annotation body"
       ~type_:[ Object ]
       ~properties:
         [
           ( "source",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "The '@id' of the resource the mark belongs to (W3C \
                  target.source). Routes the submit to the state unit bound to \
                  that resource — without it, N mounted units each create the \
                  annotation (N copies on N resources)."
               () );
           ("motivation", Author.schema ~ref_:(Author.ref Motivation.v) ());
           ( "selector",
             Author.schema
               ~ref_:(Author.ref Annotation_selector.v)
               ~description:"One or more W3C selectors" () );
           ( "body",
             Author.schema
               ~ref_:(Author.ref Annotation_bodies.v)
               ~description:
                 "Optional body. Omit for annotations whose motivation alone \
                  is meaningful (e.g. highlighting) or whose user-supplied \
                  content is empty (e.g. an assessing annotation saved without \
                  comment text). Shape matches Annotation.body."
               () );
         ]
       ~required:[ "source"; "motivation"; "selector" ]
       ())
