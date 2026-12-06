open Xynolog_protocol_schema

let v =
  Author.component "YieldUpdateCommand"
    (Author.schema
       ~description:
         "Bus command to update a yielded resource's storage content."
       ~type_:[ Object ]
       ~properties:
         [
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "Authenticated user's DID, injected by the /bus/emit gateway. \
                  Clients do not set this."
               () );
           ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
           ( "storageUri",
             Author.schema
               ~description:
                 "The caller's instruction for WHERE the bytes are — not a \
                  copy of the stored fact. The stored location lives on the \
                  resource's primary Representation \
                  (`Representation.storageUri`), which is its single home; \
                  this field is the message that puts it there. Working-tree \
                  URI, only file:// is supported (e.g. \
                  file://docs/overview.md)."
               ~type_:[ String ] () );
           ("contentChecksum", Author.schema ~type_:[ String ] ());
           ( "byteSize",
             Author.schema ~type_:[ Integer ] ~minimum:0.
               ~maximum:9007199254740991. () );
         ]
       ~required:[ "resourceId"; "storageUri"; "contentChecksum"; "byteSize" ]
       ())
