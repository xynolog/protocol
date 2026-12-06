open Xynolog_protocol_schema

let v =
  Author.component "Motivation"
    (Author.schema
       ~description:
         "Xynolog-supported W3C Web Annotation motivations - \
          https://www.w3.org/TR/annotation-vocab/#motivation"
       ~type_:[ String ]
       ~enum:
         [
           String_literal "assessing";
           String_literal "commenting";
           String_literal "highlighting";
           String_literal "linking";
           String_literal "tagging";
         ]
       ())
