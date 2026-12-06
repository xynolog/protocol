open Xynolog_protocol_schema

let v =
  Author.schema_file "archivist" "AnchoredTextEntries"
    (Author.schema
       ~description:
         "The keys of the entries the anchored-text store holds under the \
          stamp last stated: one checksum for each set of bytes whose text is \
          stored, in no order."
       ~type_:[ Object ]
       ~properties:
         [
           ( "checksums",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~description:
                      "The SHA-256 of the bytes the text was derived from, as \
                       64 lower-case hexadecimal digits: the key the entry is \
                       filed under."
                    ~type_:[ String ] ~pattern:"^[0-9a-f]{64}$" ())
               () );
         ]
       ~required:[ "checksums" ] ~additional_properties:(Boolean_schema false)
       ())
