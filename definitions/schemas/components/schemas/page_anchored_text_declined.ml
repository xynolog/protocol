open Xynolog_protocol_schema

let v =
  Author.component "PageAnchoredTextDeclined"
    (Author.schema
       ~description:"A decline: the content was read, and gave no text."
       ~type_:[ Object ]
       ~properties:[ Extraction_declined.declined ]
       ~required:[ "declined" ] ~additional_properties:(Boolean_schema false) ())
