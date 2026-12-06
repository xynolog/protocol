open Xynolog_protocol_schema

let v =
  Author.component "BindBodyUpdated"
    (Author.schema
       ~description:
         "Void success reply emitted on the bind:body-updated channel after \
          bind:update-body has been applied, matched to the originating \
          command by correlationId."
       ~type_:[ Object ] ~properties:[] ())
