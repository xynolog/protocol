open Xynolog_protocol_schema

let v =
  Author.component "AnchoredTextAnswer"
    (Author.schema
       ~description:
         "What a reader gets when it asks for a resource's coordinate map: the \
          map, a stored decline, or a named absence.\n\n\
          Distinct from `ExtractionOutcome` on purpose. That type is what the \
          STORE holds and what an extractor RETURNS — neither of which can \
          ever be 'not yet'. This is the read answer, which can, so widening \
          ExtractionOutcome itself would have put an impossible state into the \
          store's own type.\n\n\
          Flat, one discriminant: every member carries `kind`, rather than \
          nesting an outcome inside a status envelope and giving the wire two \
          `kind` fields at different depths."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Extracted_text.v) ();
           Author.schema ~ref_:(Author.ref Extraction_declined.v) ();
           Author.schema ~ref_:(Author.ref Anchored_text_absent.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                ("extracted", Extracted_text.v);
                ("declined", Extraction_declined.v);
                ("not-yet", Anchored_text_absent.v);
                ("no-map", Anchored_text_absent.v);
                ("unknown", Anchored_text_absent.v);
              ]
            "kind")
       ())
