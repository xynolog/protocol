open Xynolog_protocol_schema

let v =
  Author.component "AnnotationBody"
    (Author.schema
       ~description:
         "An annotation's body: a TextualBody carries text the annotation \
          states (entity tags, descriptions, comments), a SpecificResource \
          points at what it links to. Tell them apart by `type`, which is \
          required on both and single-valued — a consumer never has to probe \
          for which fields happen to be present."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref Textual_body.v) ();
           Author.schema ~ref_:(Author.ref Specific_resource.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:
              [
                ("TextualBody", Textual_body.v);
                ("SpecificResource", Specific_resource.v);
              ]
            "type")
       ())
