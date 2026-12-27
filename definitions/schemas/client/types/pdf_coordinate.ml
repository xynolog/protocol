open Xynolog_protocol_schema

let v =
  Author.schema_file "client/types" "PdfCoordinate"
    (Author.schema ~title:"PdfCoordinate"
       ~description:
         "A rectangle on a page of a PDF, in PDF points from the page's \
          bottom-left corner, y increasing upward: what the value of a PDF's \
          FragmentSelector names. RFC 3778, whose parameters that value has, \
          measures from the top left corner instead."
       ~type_:[ Object ]
       ~properties:
         [
           ( "page",
             Author.schema ~description:"The page the rectangle is on."
               ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. () );
           ( "x",
             Author.schema ~description:"The rectangle's left edge."
               ~type_:[ Number ] () );
           ( "y",
             Author.schema ~description:"The rectangle's bottom edge."
               ~type_:[ Number ] () );
           ( "width",
             Author.schema ~description:"The rectangle's width."
               ~type_:[ Number ] () );
           ( "height",
             Author.schema ~description:"The rectangle's height."
               ~type_:[ Number ] () );
         ]
       ~required:[ "page"; "x"; "y"; "width"; "height" ]
       ~additional_properties:(Boolean_schema false) ())
