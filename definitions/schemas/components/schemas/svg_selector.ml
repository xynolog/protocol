open Xynolog_protocol_schema

let v =
  Author.component "SvgSelector"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "SvgSelector" ]
               () );
           ( "value",
             Author.schema
               ~description:
                 "SVG markup defining the region (must include xmlns attribute)"
               ~type_:[ String ] () );
         ]
       ~required:[ "type"; "value" ] ())
