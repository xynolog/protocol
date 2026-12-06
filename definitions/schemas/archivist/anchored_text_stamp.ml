open Xynolog_protocol_schema

let v =
  Author.schema_file "archivist" "AnchoredTextStamp"
    (Author.schema
       ~description:
         "The stamp an anchored-text store's entries are taken under: which \
          PDF reader and which OCR engine derived them. Its writer states it \
          before it writes or lists an entry; an entry stored under another \
          stamp is answered to no reader."
       ~type_:[ Object ]
       ~properties:
         [
           ( "stamp",
             Author.schema
               ~description:
                 "The stamp: no white space, since it is held in a file of one \
                  line."
               ~type_:[ String ] ~min_length:1 ~pattern:"^\\S+$" () );
         ]
       ~required:[ "stamp" ] ~additional_properties:(Boolean_schema false) ())
