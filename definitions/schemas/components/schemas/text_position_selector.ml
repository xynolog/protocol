open Xynolog_protocol_schema

let v =
  Author.component "TextPositionSelector"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "TextPositionSelector" ]
               () );
           ( "start",
             Author.schema
               ~description:
                 "Offset into the resource's decoded text, exactly as decoded, \
                  in Unicode code points from its start: where the selected \
                  text starts."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "end",
             Author.schema
               ~description:
                 "Offset into the resource's decoded text, exactly as decoded, \
                  in Unicode code points from its start: just past where the \
                  selected text ends."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
         ]
       ~required:[ "type"; "start"; "end" ] ())
