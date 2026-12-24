open Xynolog_protocol_schema

let v =
  Author.component "PageAnchoredTextExtracted"
    (Author.schema
       ~description:
         "A text, where each of its words is on the pages, and how the text \
          was read."
       ~type_:[ Object ]
       ~properties:
         [
           ( "text",
             Author.schema
               ~description:"Reading-order text of the whole resource."
               ~type_:[ String ] () );
           ( "lines",
             Author.schema
               ~description:
                 "Where each word of `text` is, line by line. The words of a \
                  line are packed under what they share, and a line's place \
                  in the list says nothing of its place in the text."
               ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~description:
                      "Words that share a page, a baseline and a height."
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
                              "The words' vertical position in PDF points, \
                               from the bottom of the page."
                            ~type_:[ Number ] () );
                        ( "h",
                          Author.schema
                            ~description:"The words' height in PDF points."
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
               ~description:"How the text was read." () );
           ( "pdfClass",
             Author.schema ~ref_:(Author.ref Pdf_class.v)
               ~description:
                 "The class the PDF was sorted into, when the text was read \
                  from a PDF."
               () );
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
                 "The pages nothing was read from, counted from 1, when there \
                  are any."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Integer ] ~minimum:1.
                    ~maximum:9007199254740991. ())
               () );
         ]
       ~required:[ "text"; "lines"; "method" ]
       ~additional_properties:(Boolean_schema false) ())
