open Xynolog_protocol_schema

let v =
  Author.component "FrameAddOkResponse"
    (Author.schema ~description:"What the command did to the KB's vocabulary."
       ~type_:[ Object ]
       ~properties:
         [
           ( "changed",
             Author.schema
               ~description:
                 "Whether the vocabulary changed. False when it had the entity \
                  type, or an equal tag schema under the same id: nothing was \
                  recorded, and no event follows."
               ~type_:[ Boolean ] () );
         ]
       ~required:[ "changed" ] ())
