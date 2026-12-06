open Xynolog_protocol_schema

let v =
  Author.component "ExtractedText"
    (Author.schema
       ~description:
         "A successful extraction: the anchored text plus its provenance. The \
          'extracted' member of ExtractionOutcome, the record the \
          anchored-text store holds."
       ~all_of:
         [
           Author.schema ~ref_:(Author.ref Anchored_text.v) ();
           Author.schema ~type_:[ Object ]
             ~properties:
               [
                 ( "kind",
                   Author.schema
                     ~description:
                       "Discriminant — both ExtractionOutcome members carry \
                        `kind`, single-valued: the category here, the detail \
                        in `method`."
                     ~type_:[ String ]
                     ~enum:[ String_literal "extracted" ]
                     () );
                 ( "method",
                   Author.schema
                     ~ref_:(Author.ref Extraction_method.v)
                     ~description:"How the text was extracted." () );
                 ( "pdfClass",
                   Author.schema ~ref_:(Author.ref Pdf_class.v)
                     ~description:
                       "PDF classification, when the source was a PDF."
                     () );
                 ( "ocrConfidence",
                   Author.schema
                     ~ref_:(Author.ref Ocr_confidence.v)
                     ~description:
                       "How well the engine read the pixels, when any of this \
                        text came from OCR."
                     () );
                 ( "unreadPages",
                   Author.schema
                     ~description:
                       "1-indexed pages this extraction could not read — \
                        present only for partially covered documents (class \
                        C)."
                     ~type_:[ Array ]
                     ~items:
                       (Author.schema ~type_:[ Integer ] ~minimum:1.
                          ~maximum:9007199254740991. ())
                     () );
               ]
             ~required:[ "kind"; "method" ] ();
         ]
       ())
