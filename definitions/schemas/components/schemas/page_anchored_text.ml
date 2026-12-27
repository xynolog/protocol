open Xynolog_protocol_schema

let media_type = "application/vnd.xynolog.anchored-text+json"

let v =
  Author.component "PageAnchoredText"
    (Author.schema
       ~description:
         "What the bytes of an anchored text are, as JSON, where its words \
          have places on pages: the text with each word's place, the words \
          packed in lines, or a decline naming why there is no text. \
          definitions/tables/text/unpack_cases.ml states the ExtractionOutcome \
          each unpacks to, and what is refused that no schema can state."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Page_anchored_text_extracted.v) ();
           Author.schema ~ref_:(Author.ref Page_anchored_text_declined.v) ();
         ]
       ())
