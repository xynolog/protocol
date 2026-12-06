open Xynolog_protocol_schema

let v =
  Author.schema_file "archivist" "AnchoredTextWrite"
    (Author.schema
       ~description:
         "A write of an anchored-text entry for the bytes of one resource: \
          what the Smelter derived from them, and their checksum. The \
          Archivist files the entry under the checksum, so every resource \
          whose bytes those are has it, and refuses the write when the \
          resource's first representation has other bytes."
       ~type_:[ Object ]
       ~properties:
         [
           ( "contentChecksum",
             Author.schema
               ~description:
                 "The SHA-256 of the bytes the text was derived from, as 64 \
                  lower-case hexadecimal digits: the key the entry is filed \
                  under."
               ~type_:[ String ] ~pattern:"^[0-9a-f]{64}$" () );
           ("entry", Author.schema ~ref_:(Author.ref Anchored_text_entry.v) ());
         ]
       ~required:[ "contentChecksum"; "entry" ]
       ~additional_properties:(Boolean_schema false) ())
