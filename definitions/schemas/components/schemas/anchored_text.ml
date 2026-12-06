open Xynolog_protocol_schema

let v =
  Author.component "AnchoredText"
    (Author.schema
       ~description:
         "Text paired with the geometry that indexes it — the minimum needed \
          to turn a range of the text, two offsets counted in Unicode code \
          points, into a selection, or a rectangle into a quote. \
          Whole-resource: a producer iterates page by page, but every consumer \
          wants one map."
       ~type_:[ Object ]
       ~properties:
         [
           ( "text",
             Author.schema
               ~description:"Reading-order text of the whole resource."
               ~type_:[ String ] () );
           ( "items",
             Author.schema
               ~description:
                 "Positioned runs indexing `text`, roughly one per word."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Pdf_text_item.v) ())
               () );
         ]
       ~required:[ "text"; "items" ] ())
