open Xynolog_protocol_schema

let v =
  Author.component "ExtractionDeclined"
    (Author.schema
       ~description:
         "A named decline: extraction ran and yielded nothing, by class. A \
          first-class, cacheable outcome — 'we ran and there was nothing' \
          costs a full recognition pass to discover."
       ~type_:[ Object ]
       ~properties:
         [
           ( "kind",
             Author.schema
               ~description:
                 "Discriminant — both ExtractionOutcome members carry `kind`, \
                  single-valued: the category here, the detail in `declined`."
               ~type_:[ String ]
               ~enum:[ String_literal "declined" ]
               () );
           ( "declined",
             Author.schema
               ~ref_:(Author.ref Extraction_declined_reason.v)
               ~description:"Why extraction yielded nothing, by class." () );
         ]
       ~required:[ "kind"; "declined" ] ())
