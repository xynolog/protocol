open Xynolog_protocol_schema

let v =
  Author.component "MarkUpdateEntityTypesCommand"
    (Author.schema
       ~description:"Bus command to replace the entity types on a resource."
       ~type_:[ Object ]
       ~properties:
         [
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Authenticated user's DID, injected by the /bus/emit gateway. \
                  Clients do not set this."
               () );
           Instrument.on_command;
           ( "currentEntityTypes",
             Author.schema ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
           ( "updatedEntityTypes",
             Author.schema ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
         ]
       ~required:[ "resourceId"; "currentEntityTypes"; "updatedEntityTypes" ]
       ())
