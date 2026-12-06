open Xynolog_protocol_schema

let v =
  Author.component "DirectoryEntry"
    (Author.schema
       ~description:
         "One entry in a directory listing: a file, which may carry the \
          resource it was ingested as, or a subdirectory. Tell them apart by \
          `type`, which is required on both and single-valued."
       ~one_of:
         [
           Author.schema ~ref_:(Author.ref File_entry.v) ();
           Author.schema ~ref_:(Author.ref Dir_entry.v) ();
         ]
       ~discriminator:
         (Author.discriminator
            ~mapping:[ ("file", File_entry.v); ("dir", Dir_entry.v) ]
            "type")
       ())
