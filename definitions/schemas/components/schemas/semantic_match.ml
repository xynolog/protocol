open Xynolog_protocol_schema

let v =
  Author.component "SemanticMatch"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "text",
             Author.schema ~description:"The chunk text that matched"
               ~type_:[ String ] () );
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:"Source resource ID" () );
           ( "resourceName",
             Author.schema
               ~description:
                 "The source resource's display name, resolved from its view \
                  at gather time. Required: a match card must name its source, \
                  and corpus matches routinely come from outside the graph \
                  neighborhood, so there is no node to borrow a name from. A \
                  match whose source no longer resolves to a view is dropped \
                  by the producer rather than served nameless."
               ~type_:[ String ] () );
           ( "annotationId",
             Author.schema
               ~ref_:(Author.ref Annotation_id.v)
               ~description:
                 "Source annotation ID, if the match is from an annotation"
               () );
           ( "score",
             Author.schema ~description:"Cosine similarity score (0-1)"
               ~type_:[ Number ] () );
           ( "entityTypes",
             Author.schema ~description:"Entity types on the matched passage"
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
           ( "machineRead",
             Author.schema
               ~description:
                 "True when this passage's text was recognized from pixels \
                  (OCR of a scanned page) rather than read from the document. \
                  Absent means read directly — the common case — so the flag \
                  is only present where it changes how the text should be \
                  trusted. It travels with the passage because a consumer \
                  receives the chunk with no document attached and cannot \
                  recompute how the text was obtained."
               ~type_:[ Boolean ] () );
         ]
       ~required:[ "text"; "resourceId"; "resourceName"; "score" ]
       ())
