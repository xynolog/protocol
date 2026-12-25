open Xynolog_protocol_schema

let v =
  Author.component "YieldUpdateCommand"
    (Author.schema
       ~description:"Bus command to record new bytes of a resource's display."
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
                 "Where the new bytes are: the place of the resource's \
                  display, which an update leaves where it is. Any other is \
                  refused. Working-tree URI, only file:// is supported (e.g. \
                  file://docs/overview.md)."
               ~type_:[ String ] () );
           ("contentChecksum", Author.schema ~type_:[ String ] ());
           ( "byteSize",
             Author.schema ~type_:[ Integer ] ~minimum:0.
               ~maximum:9007199254740991. () );
         ]
       ~required:[ "resourceId"; "storageUri"; "contentChecksum"; "byteSize" ]
       ())
