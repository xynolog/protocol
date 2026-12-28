open Xynolog_protocol_schema

let reasons : Schema.literal list =
  [
    String_literal "no-text-layer";
    String_literal "encrypted";
    String_literal "corrupt";
    String_literal "too-large";
    String_literal "language-not-taken";
  ]

let v =
  Author.component "ExtractionDeclinedReason"
    (Author.schema ~description:"Why extraction yielded nothing, by class."
       ~type_:[ String ] ~enum:reasons ())
