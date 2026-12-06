open Xynolog_protocol_schema

let v =
  Author.component "ExtractionOutcome"
    (Author.schema
       ~description:
         "The full outcome of text extraction for one representation — the \
          record the anchored-text store holds and the wire serves. \
          Discriminated on `kind`: 'extracted' — the anchored text with its \
          provenance; 'declined' — a named decline. ocrConfidence is \
          extraction quality for operators, deliberately not anchor \
          confidence."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Extracted_text.v) ();
           Author.schema ~ref_:(Author.ref Extraction_declined.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                ("extracted", Extracted_text.v);
                ("declined", Extraction_declined.v);
              ]
            "kind")
       ())
