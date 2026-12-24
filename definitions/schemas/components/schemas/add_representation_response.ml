open Xynolog_protocol_schema

let v =
  Author.component "AddRepresentationResponse"
    (Author.schema
       ~description:
         "The representation an upload added, as the resource now holds it. \
          Bytes the resource held already add nothing, and the answer is the \
          representation that holds them: its `rel` and `storageUri` are its \
          own, and may not be the upload's."
       ~type_:[ Object ]
       ~properties:
         [
           ( "representation",
             Author.schema ~ref_:(Author.ref Representation.v) () );
         ]
       ~required:[ "representation" ] ())
