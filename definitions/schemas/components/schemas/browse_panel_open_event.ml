open Xynolog_protocol_schema

let v =
  Author.component "BrowsePanelOpenEvent"
    (Author.schema ~description:"Emitted when a browse panel is opened"
       ~type_:[ Object ]
       ~properties:
         [
           ("panel", Author.schema ~type_:[ String ] ());
           ( "scrollToAnnotationId",
             Author.schema ~ref_:(Author.ref Annotation_id.v) () );
           ("motivation", Author.schema ~ref_:(Author.ref Motivation.v) ());
           ("anchorRect", Author.schema ~ref_:(Author.ref Anchor_rect.v) ());
         ]
       ~required:[ "panel" ] ())
