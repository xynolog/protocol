open Xynolog_protocol_schema

let v =
  Author.component "BusEmitRequest"
    (Author.schema
       ~description:
         "One event for the bus. `channel` names a channel of the bus registry \
          (definitions/tables/bus/registry.ml) and `payload` must match the \
          schema the registry's `validate` names for it. `scope` publishes a \
          resource-bound broadcast to that resource's subscribers only; \
          everything else is unscoped. `clientId` and `correlationId` are \
          routing facts beside the payload, never inside it."
       ~type_:[ Object ]
       ~properties:
         [
           ( "channel",
             Author.schema ~description:"A channel of the bus registry."
               ~type_:[ String ] ~min_length:1 () );
           ( "payload",
             Author.schema
               ~description:
                 "The channel's payload, validated against the schema its \
                  registry entry names. `_userId` and `_roles` are the \
                  gateway's to write: whatever a caller puts there is \
                  replaced."
               ~type_:[ Object ] ~additional_properties:(Boolean_schema true) ()
           );
           ( "scope",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "The resource scope of a resource-bound broadcast. Publishers \
                  of those broadcasts only; a command or request never carries \
                  one."
               () );
           ( "clientId",
             Author.schema
               ~description:
                 "The address this request's reply is delivered to: the emit \
                  claims `correlationId` for this clientId and the verified \
                  principal. Required when `channel` is a registry operation's \
                  request and a correlationId is present; ignored otherwise. \
                  An empty string counts as absent."
               ~type_:[ String ] () );
           ( "correlationId",
             Author.schema
               ~description:
                 "Pairs a reply with its request. On a registry operation's \
                  request it claims the id: a second claim of a live id is \
                  refused with 409. Replies carry it back on the frame, never \
                  in the payload."
               ~type_:[ String ] ~min_length:1 () );
         ]
       ~required:[ "channel"; "payload" ] ())
