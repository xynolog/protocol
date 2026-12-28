open Xynolog_protocol_schema

let v =
  Author.component "SmeltSettled"
    (Author.schema
       ~description:
         "The payload of `smelt:settled`: the Smelter's decision for one \
          resource's content, keyed by the checksum of the bytes it inspected. \
          `indexed`: the content is in the vector index. `skipped`: it \
          declined, and `reason` says why."
       ~type_:[ Object ]
       ~properties:
         [
           ( "resourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:"The resource whose content was inspected." () );
           ( "contentChecksum",
             Author.schema ~description:"The checksum of the bytes inspected."
               ~type_:[ String ] () );
           ( "outcome",
             Author.schema ~type_:[ String ]
               ~enum:[ String_literal "indexed"; String_literal "skipped" ]
               () );
           ( "reason",
             Author.schema ~description:"Why the content was skipped."
               ~type_:[ String ]
               ~enum:
                 [
                   String_literal "no-extractor";
                   String_literal "empty";
                   String_literal "no-text-layer";
                   String_literal "encrypted";
                   String_literal "corrupt";
                   String_literal "too-large";
                   String_literal "language-not-taken";
                 ]
               () );
         ]
       ~required:[ "resourceId"; "contentChecksum"; "outcome" ]
       ())
