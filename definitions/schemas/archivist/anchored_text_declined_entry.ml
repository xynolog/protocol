open Xynolog_protocol_schema

let v =
  Author.schema_file "archivist" "AnchoredTextDeclinedEntry"
    (Author.schema
       ~description:"The bytes were declined: no text is extracted from them."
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
           ( "declined",
             Author.schema
               ~ref_:(Author.ref Extraction_declined_reason.v)
               ~description:"Why extraction yielded nothing, by class." () );
         ]
       ~required:[ "v"; "stamp"; "declined" ]
       ~additional_properties:(Boolean_schema false) ())
