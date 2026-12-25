open Xynolog_protocol_schema

let v =
  Author.component "FrameAddTagSchemaCommand"
    (Author.schema
       ~description:
         "Bus command to register a tag schema with the KB's runtime registry. \
          Carried on the `frame:add-tag-schema` channel — Frame is the \
          schema-layer flow that owns vocabulary writes. Most-recent \
          registration of a given `schema.id` wins; the projection reflects \
          the latest content. Identical re-registrations are silent; differing \
          content overwrites and logs a warning."
       ~type_:[ Object ]
       ~properties:
         [
           ("schema", Author.schema ~ref_:(Author.ref Tag_schema.v) ());
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Authenticated user's DID, injected by the /bus/emit gateway. \
                  Clients do not set this."
               () );
           Instrument.on_command;
         ]
       ~required:[ "schema" ] ())
