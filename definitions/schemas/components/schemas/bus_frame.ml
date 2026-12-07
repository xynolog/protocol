open Xynolog_protocol_schema

let v =
  Author.component "BusFrame"
    (Author.schema
       ~description:
         "One frame of the bus stream, as the `data` line of a `bus-event` \
          message carries it (JSON-serialised on one line). `payload` is the \
          channel's payload as its registry entry declares it. A frame on a \
          scoped subscription carries the scope it was published on; a \
          correlated reply carries the `correlationId` of the request it \
          answers."
       ~type_:[ Object ]
       ~properties:
         [
           ( "channel",
             Author.schema
               ~description:
                 "A channel of the bus registry \
                  (definitions/tables/bus/registry.ml)."
               ~type_:[ String ] ~min_length:1 () );
           ( "correlationId",
             Author.schema
               ~description:
                 "The request this frame answers. Present on correlated \
                  replies; absent otherwise."
               ~type_:[ String ] ~min_length:1 () );
           ( "payload",
             Author.schema
               ~description:
                 "The channel's payload. A replayed persisted event is the \
                  stored event itself, whose `metadata.sequenceNumber` the \
                  message id carries."
               ~type_:[ Object ] ~additional_properties:(Boolean_schema true) ()
           );
           ( "scope",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "The resource scope the frame was published on. Present \
                  exactly when it arrived through a `scoped` entry of the \
                  subscription."
               () );
         ]
       ~required:[ "channel"; "payload" ]
       ~additional_properties:(Boolean_schema false) ())
