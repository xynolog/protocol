open Xynolog_protocol_schema

let v =
  Author.component "MarkArchiveCommand"
    (Author.schema
       ~description:
         "Bus command to archive a resource and optionally remove the file it \
          names."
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
           ( "storageUri",
             Author.schema
               ~description:
                 "Optional: where the resource's bytes live, so the archive \
                  can act on the file. An instruction to this handler, not a \
                  copy of the stored fact (that lives on the display). \
                  Working-tree URI, only file:// is supported."
               ~type_:[ String ] () );
           ("keepFile", Author.schema ~type_:[ Boolean ] ());
         ]
       ~required:[ "resourceId" ] ())
