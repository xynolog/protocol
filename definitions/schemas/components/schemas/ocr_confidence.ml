open Xynolog_protocol_schema

let v =
  Author.component "OcrConfidence"
    (Author.schema ~description:"How well an OCR engine read the pixels."
       ~type_:[ Object ]
       ~properties:
         [
           ( "mean",
             Author.schema ~description:"Mean per-word confidence, 0-100."
               ~type_:[ Number ] () );
           ( "lowConfidenceWords",
             Author.schema ~description:"Words the engine was unsure of."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "totalWords",
             Author.schema ~type_:[ Integer ] ~minimum:0.
               ~maximum:9007199254740991. () );
         ]
       ~required:[ "mean"; "lowConfidenceWords"; "totalWords" ]
       ())
