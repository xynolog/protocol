open Xynolog_protocol_schema

let v =
  Author.component "FrameAddEntityTypeCommand"
    (Author.schema
       ~description:
         "Bus command to add a new entity type to the KB's vocabulary. Carried \
          on the `frame:add-entity-type` channel — Frame is the schema-layer \
          flow that owns vocabulary writes."
       ~type_:[ Object ]
       ~properties:
         [
           ("tag", Author.schema ~type_:[ String ] ());
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Authenticated user's DID, injected by the /bus/emit gateway. \
                  Clients do not set this."
               () );
           Instrument.on_command;
         ]
       ~required:[ "tag" ] ())
