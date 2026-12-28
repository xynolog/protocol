open Xynolog_protocol_schema

let v =
  Author.component "YieldCloneCreateCommand"
    (Author.schema
       ~description:
         "Bus command to create a cloned resource from a clone token. The \
          copy's bytes are a file of the working tree BEFORE this command is \
          emitted, because bytes never travel over the bus — the command \
          carries the storage coordinates, never content. A copy whose bytes \
          are uploaded is made by the upload, which carries the token."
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
           ("token", Author.schema ~type_:[ String ] ());
           ("name", Resource_upload.given_name "What the copy is called.");
           ( "storageUri",
             Author.schema
               ~description:
                 "Where the caller already wrote the clone's bytes — an \
                  instruction, not a copy of the stored fact (that lives on \
                  the clone's display). It names a file that is there already \
                  and that no resource holds, by whatever name of the place, \
                  though the file be gone. Working-tree URI, only file:// is \
                  supported."
               ~type_:[ String ] () );
           ("contentChecksum", Author.schema ~type_:[ String ] ());
           ( "byteSize",
             Author.schema ~type_:[ Integer ] ~minimum:0.
               ~maximum:9007199254740991. () );
           ("format", Author.schema ~ref_:(Author.ref Content_format.v) ());
           ("archiveOriginal", Author.schema ~type_:[ Boolean ] ());
         ]
       ~required:
         [
           "token";
           "name";
           "storageUri";
           "contentChecksum";
           "byteSize";
           "format";
         ]
       ())
