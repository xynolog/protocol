open Xynolog_protocol_schema

let v =
  Author.component "MarkArchiveCommand"
    (Author.schema ~description:"Bus command to archive a resource."
       ~type_:[ Object ]
       ~properties:
         [
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Authenticated user's DID, injected by the /bus/emit gateway. \
                  Clients do not set this."
               () );
           Instrument.on_command;
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
         ]
       ~required:[ "resourceId" ] ())
