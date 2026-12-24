open Xynolog_protocol_schema

let v =
  Author.component "PageAnchoredTextDeclined"
    (Author.schema
       ~description:"A decline: the content was read, and gave no text."
       ~type_:[ Object ]
       ~properties:
         [
           ( "declined",
             Author.schema
               ~ref_:(Author.ref Extraction_declined_reason.v)
               ~description:"Why there is no text." () );
         ]
       ~required:[ "declined" ]
       ~additional_properties:(Boolean_schema false) ())
