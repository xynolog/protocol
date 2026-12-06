open Xynolog_protocol_schema

let v =
  Author.component "TextQuoteSelector"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "TextQuoteSelector" ]
               () );
           ("exact", Author.schema ~type_:[ String ] ());
           ("prefix", Author.schema ~type_:[ String ] ());
           ("suffix", Author.schema ~type_:[ String ] ());
         ]
       ~required:[ "type"; "exact" ] ())
