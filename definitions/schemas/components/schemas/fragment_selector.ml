open Xynolog_protocol_schema

let v =
  Author.component "FragmentSelector"
    (Author.schema
       ~description:
         "W3C Web Annotation FragmentSelector for media fragment identifiers \
          (RFC 3778 for PDFs)"
       ~type_:[ Object ]
       ~properties:
         [
           ( "type",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "FragmentSelector" ]
               () );
           ( "value",
             Author.schema
               ~description:
                 "Media fragment identifier (e.g., \
                  'page=1&viewrect=100,200,50,30' for PDF)"
               ~type_:[ String ]
               ~examples:[ `String "page=1&viewrect=100,200,50,30" ]
               () );
           ( "conformsTo",
             Author.schema
               ~description:"URI identifying the fragment syntax specification"
               ~type_:[ String ]
               ~examples:[ `String "http://tools.ietf.org/rfc/rfc3778" ]
               () );
         ]
       ~required:[ "type"; "value" ] ())
