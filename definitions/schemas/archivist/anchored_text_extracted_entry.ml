open Xynolog_protocol_schema

let v =
  Author.schema_file "archivist" "AnchoredTextExtractedEntry"
    (Author.schema
       ~description:
         "The text extracted from the bytes, where each word is on the page, \
          and how it was extracted."
       ~type_:[ Object ]
       ~properties:
         [
           ( "v",
             Author.schema ~description:"The entry format." ~type_:[ Integer ]
               ~enum:[ Int_literal 3 ] ~minimum:1. ~maximum:9007199254740991. ()
           );
           ( "stamp",
             Author.schema
               ~description:
                 "The stamp the entry was derived under: the PDF reader's and \
                  the OCR engine's. A reader takes the entry only when it \
                  equals the stamp the Smelter last stated."
               ~type_:[ String ] ~min_length:1 () );
           ( "text",
             Author.schema ~description:"The extracted text." ~type_:[ String ]
               () );
           ( "lines",
             Author.schema
               ~description:
                 "Where each word of `text` is, line by line, in reading order."
               ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~description:
                      "One line of text: the words that share a page, a \
                       baseline and a height."
                    ~type_:[ Object ]
                    ~properties:
                      [
                        ( "p",
                          Author.schema ~description:"The page, counted from 1."
                            ~type_:[ Integer ] ~minimum:1.
                            ~maximum:9007199254740991. () );
                        ( "y",
                          Author.schema
                            ~description:
                              "The line's vertical position in PDF points, \
                               from the bottom of the page."
                            ~type_:[ Number ] () );
                        ( "h",
                          Author.schema
                            ~description:"The line's height in PDF points."
                            ~type_:[ Number ] () );
                        ( "words",
                          Author.schema
                            ~description:
                              "Each word as `[x, width, start, end]`: its \
                               horizontal position and width in PDF points, \
                               and the offsets of its text in `text`, which \
                               are whole numbers of Unicode code points from \
                               the start of `text`."
                            ~type_:[ Array ]
                            ~items:
                              (Author.schema ~type_:[ Array ]
                                 ~items:(Author.schema ~type_:[ Number ] ())
                                 ~min_items:4 ~max_items:4 ())
                            () );
                      ]
                    ~required:[ "p"; "y"; "h"; "words" ]
                    ~additional_properties:(Boolean_schema false) ())
               () );
           ( "method",
             Author.schema
               ~ref_:(Author.ref Extraction_method.v)
               ~description:"How the text was extracted." () );
           ( "pdfClass",
             Author.schema ~ref_:(Author.ref Pdf_class.v)
               ~description:"PDF classification, when the source was a PDF." ()
           );
           ( "ocrConfidence",
             Author.schema
               ~ref_:(Author.ref Ocr_confidence.v)
               ~description:
                 "How well the engine read the pixels, when any of this text \
                  came from OCR."
               () );
           ( "unreadPages",
             Author.schema
               ~description:
                 "1-indexed pages this extraction could not read — present \
                  only for partially covered documents (class C)."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Integer ] ~minimum:1.
                    ~maximum:9007199254740991. ())
               () );
         ]
       ~required:[ "v"; "stamp"; "text"; "lines"; "method" ]
       ~additional_properties:(Boolean_schema false) ())
