open Xynolog_protocol_schema

let v =
  Author.component "AnchorRect"
    (Author.schema
       ~description:
         "Where a clicked annotation's element is on the viewer's screen: its \
          rectangle in viewport pixels, as a DOM rectangle states it. A \
          viewer's own geometry: it rides a viewer's local frames, and a frame \
          another participant's screen receives carries none."
       ~type_:[ Object ]
       ~properties:
         [
           ( "x",
             Author.schema ~description:"The rectangle's horizontal origin."
               ~type_:[ Number ] () );
           ( "y",
             Author.schema ~description:"The rectangle's vertical origin."
               ~type_:[ Number ] () );
           ( "width",
             Author.schema ~description:"The rectangle's width."
               ~type_:[ Number ] () );
           ( "height",
             Author.schema ~description:"The rectangle's height."
               ~type_:[ Number ] () );
           ( "top",
             Author.schema ~description:"The rectangle's top edge."
               ~type_:[ Number ] () );
           ( "right",
             Author.schema ~description:"The rectangle's right edge."
               ~type_:[ Number ] () );
           ( "bottom",
             Author.schema ~description:"The rectangle's bottom edge."
               ~type_:[ Number ] () );
           ( "left",
             Author.schema ~description:"The rectangle's left edge."
               ~type_:[ Number ] () );
         ]
       ~required:
         [ "x"; "y"; "width"; "height"; "top"; "right"; "bottom"; "left" ]
       ())
