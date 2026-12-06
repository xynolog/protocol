open Xynolog_protocol_schema

let v =
  Author.component "BodyPurpose"
    (Author.schema
       ~description:
         "W3C Web Annotation body purpose vocabulary - \
          https://www.w3.org/TR/annotation-vocab/#motivation"
       ~type_:[ String ]
       ~enum:
         [
           String_literal "assessing";
           String_literal "bookmarking";
           String_literal "classifying";
           String_literal "commenting";
           String_literal "describing";
           String_literal "editing";
           String_literal "highlighting";
           String_literal "identifying";
           String_literal "linking";
           String_literal "moderating";
           String_literal "questioning";
           String_literal "replying";
           String_literal "tagging";
         ]
       ())
