open Xynolog_protocol_schema

let v =
  Author.component "PdfTextItem"
    (Author.schema
       ~description:
         "One positioned text run. Coordinates are PDF points with the origin \
          at the bottom-left of the page, Y increasing upward; the flip to \
          canvas pixels happens in the browser."
       ~type_:[ Object ]
       ~properties:
         [
           ( "start",
             Author.schema
               ~description:
                 "Offset into AnchoredText.text, in Unicode code points from \
                  its start, inclusive."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "end",
             Author.schema
               ~description:
                 "Offset into AnchoredText.text, in Unicode code points from \
                  its start, exclusive."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "page",
             Author.schema ~description:"1-indexed page number."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ("x", Author.schema ~type_:[ Number ] ());
           ("y", Author.schema ~type_:[ Number ] ());
           ("width", Author.schema ~type_:[ Number ] ());
           ("height", Author.schema ~type_:[ Number ] ());
         ]
       ~required:[ "start"; "end"; "page"; "x"; "y"; "width"; "height" ]
       ())
