open Xynolog_protocol_schema

let v =
  Author.component "OriginLearned"
    (Author.schema
       ~description:
         "How the address a resource came from was learned, in the word of \
          whoever yielded the resource. 'given': the application the content \
          was in handed the address over with it. 'read': the address was \
          looked for, as in the page a browser had in front, so it may be the \
          wrong one. 'stated': a person typed the address, or corrected it. \
          Never defaulted: an address whose learning is not known is not \
          recorded."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "given";
           String_literal "read";
           String_literal "stated";
         ]
       ())
